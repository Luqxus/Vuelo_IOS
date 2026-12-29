package handler

import (
	"encoding/json"
	"fmt"
	"strings"
	"testing"

	"github.com/open-runtimes/types-for-go/v4/openruntimes"
)

const planned = `"fa_flight_id": "VLO715-1",
	"origin": {"code_iata": "LHR", "timezone": "Europe/London"},
	"destination": {"code_iata": "JFK", "timezone": "America/New_York"},
	"scheduled_out": "2026-06-14T09:15:00Z", "scheduled_in": "2026-06-14T17:05:00Z", "gate_origin": "B47"`

var asked = query{"VL715", "LHR", "JFK", "2026-06-14"}

// answers gives the flight, then its track, and notes the paths asked for.
func answers(flight, track string, paths *[]string) getter {
	return func(path string, into any) error {
		*paths = append(*paths, path)
		if strings.HasSuffix(path, "/track") {
			if track == "" {
				return upstreamError{500}
			}
			return json.Unmarshal([]byte(track), into)
		}
		return json.Unmarshal([]byte(`{"flights": [{`+flight+`}]}`), into)
	}
}

func find(t *testing.T, flight, track string) (status, []string) {
	t.Helper()
	var paths []string
	answer, err := lookUp(asked, answers(flight, track, &paths))
	if err != nil {
		t.Fatal(err)
	}
	found, ok := answer.(status)
	if !ok {
		t.Fatalf("not found: %v", answer)
	}
	return found, paths
}

func TestLeadingZerosAreDropped(t *testing.T) {
	got, ok := parseQuery(`{"flight": "vl 0715", "from": "lhr", "to": "jfk", "date": "2026-06-14"}`)
	if !ok || got != asked {
		t.Errorf("got %v %v", got, ok)
	}
}

func TestAnythingElseIsRefused(t *testing.T) {
	for _, body := range []string{
		``, `[]`, `{}`, `{"flight": 715}`,
		`{"flight": "", "from": "LHR", "to": "JFK", "date": "2026-06-14"}`,
		`{"flight": "VL/../715", "from": "LHR", "to": "JFK", "date": "2026-06-14"}`,
		`{"flight": "715", "from": "LHR", "to": "JFK", "date": "2026-06-14"}`,
		`{"flight": "VL715", "from": "LONDON", "to": "JFK", "date": "2026-06-14"}`,
		`{"flight": "VL715", "from": "LHR", "to": "JFK", "date": "14 June"}`,
		`{"flight": "VL715\n", "from": "LHR", "to": "JFK", "date": "2026-06-14"}`,
	} {
		if got, ok := parseQuery(body); ok {
			t.Errorf("%s was read as %v", body, got)
		}
	}
}

func TestTimesAreEachAirportsClockAndNoTrackIsBoughtBeforeTakeOff(t *testing.T) {
	got, paths := find(t, planned, "")
	if *got.Departs != "2026-06-14T10:15:00Z" || *got.Arrives != "2026-06-14T13:05:00Z" {
		t.Errorf("departs %s, arrives %s", *got.Departs, *got.Arrives)
	}
	if *got.ETA != "2026-06-14T17:05:00Z" {
		t.Errorf("eta %s", *got.ETA)
	}
	if got.State != "scheduled" || len(paths) != 1 {
		t.Errorf("state %s after asking for %v", got.State, paths)
	}
}

func TestInTheAirTheTrackIsGivenInFeetAndNauticalMiles(t *testing.T) {
	point := `{"latitude": 51, "longitude": -1, "altitude": 370, "groundspeed": 488, "heading": 280}`
	track := `{"actual_distance": 1000, "positions": [` + strings.Repeat(point+",", 499) + point + `]}`
	got, _ := find(t, planned+`, "actual_off": "2026-06-14T09:30:00Z"`, track)
	if got.State != "enroute" || *got.DistanceFlown != 869 {
		t.Errorf("state %s, flown %d", got.State, *got.DistanceFlown)
	}
	if len(got.Positions) != maxPositions || got.Positions[0].Altitude != 37000 {
		t.Errorf("%d positions, the first at %d", len(got.Positions), got.Positions[0].Altitude)
	}
}

func TestThinningKeepsBothEnds(t *testing.T) {
	all := make([]int, 500)
	for i := range all {
		all[i] = i
	}
	if kept := thin(all); kept[0] != 0 || kept[len(kept)-1] != 499 {
		t.Errorf("kept %d to %d", kept[0], kept[len(kept)-1])
	}
}

func TestWithoutItsTrackAFlightIsStillShown(t *testing.T) {
	got, paths := find(t, planned+`, "actual_off": "2026-06-14T09:30:00Z"`, "")
	if got.State != "enroute" || got.DistanceFlown != nil || len(paths) != 2 {
		t.Errorf("got %+v after asking for %v", got, paths)
	}
	// The app can't read null where it expects a list.
	if sent, _ := json.Marshal(got); !strings.Contains(string(sent), `"positions":[]`) {
		t.Errorf("sent %s", sent)
	}
}

func TestAnotherDaysFlightIsNotMatched(t *testing.T) {
	var paths []string
	other := asked
	other.Date = "2026-06-15"
	answer, err := lookUp(other, answers(planned, "", &paths))
	if sent, _ := json.Marshal(answer); err != nil || string(sent) != `{"found":false}` {
		t.Errorf("sent %s, %v", sent, err)
	}
}

func TestWhatTheAppIsTold(t *testing.T) {
	good := `{"flight": "VL715", "from": "LHR", "to": "JFK", "date": "2026-06-14"}`
	for _, test := range []struct {
		name, user, key, body string
		err                   error
		code                  int
		want                  string
	}{
		{"signed out", "", "k", good, nil, 401, `{"error":"sign_in"}`},
		{"no key", "sam", "", good, nil, 501, `{"error":"not_set_up"}`},
		{"nonsense", "sam", "k", "?", nil, 400, `{"error":"bad_request"}`},
		{"too many lookups", "sam", "k", good, upstreamError{429}, 429, `{"error":"upstream"}`},
		{"AeroAPI down", "sam", "k", good, upstreamError{}, 502, `{"error":"upstream"}`},
		{"unknown flight", "sam", "k", good, nil, 200, `{"found":false}`},
	} {
		t.Run(test.name, func(t *testing.T) {
			t.Setenv("AEROAPI_KEY", test.key)
			var context openruntimes.Context
			context.Req.Headers = map[string]string{"x-appwrite-user-id": test.user}
			context.Req.SetBodyBinary([]byte(test.body))
			got := handle(context, func(key string) getter {
				if key != test.key {
					t.Errorf("used the key %q", key)
				}
				return func(string, any) error { return test.err }
			})
			if body := strings.TrimSpace(string(got.Body)); got.StatusCode != test.code || body != test.want {
				t.Error(fmt.Sprint("got ", got.StatusCode, " ", body))
			}
		})
	}
}
