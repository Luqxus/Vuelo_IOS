// Package handler looks a flight up in FlightAware's AeroAPI for the Vuelo app.
//
// The API key is billed per lookup, so it stays here and never goes in the app. Anyone signed in
// may look flights up. Variables:
//
//	AEROAPI_KEY  the key (mark it secret)
package handler

import (
	"cmp"
	"encoding/json"
	"errors"
	"fmt"
	"math"
	"net/http"
	"net/url"
	"os"
	"regexp"
	"strings"
	"time"
	_ "time/tzdata" // The runtime's image may have no time zones of its own.

	"github.com/open-runtimes/types-for-go/v4/openruntimes"
)

const (
	base               = "https://aeroapi.flightaware.com/aeroapi"
	nauticalPerStatute = 0.868976
	maxPositions       = 120
	clockLayout        = "2006-01-02T15:04:05Z"
)

var (
	// An airline code, then the number without the leading zeros some barcodes keep.
	identPattern   = regexp.MustCompile(`^([A-Z]{3}|[A-Z][A-Z0-9]|[0-9][A-Z])0*([0-9]{1,4}[A-Z]?)$`)
	airportPattern = regexp.MustCompile(`^[A-Z]{3}$`)
	datePattern    = regexp.MustCompile(`^[0-9]{4}-[0-9]{2}-[0-9]{2}$`)
)

// upstreamError is an answer from AeroAPI that is no use. The status is 0 if there was none.
type upstreamError struct{ status int }

// Error describes the failure, with the status AeroAPI answered.
//
// Returns: the message.
func (e upstreamError) Error() string { return fmt.Sprintf("AeroAPI answered %d", e.status) }

// What AeroAPI sends, as far as it is used. Anything may be null.

type airport struct {
	CodeIATA string `json:"code_iata"`
	Timezone string `json:"timezone"`
}

type flight struct {
	ID                  string  `json:"fa_flight_id"`
	Origin              airport `json:"origin"`
	Destination         airport `json:"destination"`
	Cancelled           bool    `json:"cancelled"`
	Diverted            bool    `json:"diverted"`
	GateOrigin          *string `json:"gate_origin"`
	TerminalOrigin      *string `json:"terminal_origin"`
	GateDestination     *string `json:"gate_destination"`
	TerminalDestination *string `json:"terminal_destination"`
	DepartureDelay      *int    `json:"departure_delay"`
	ArrivalDelay        *int    `json:"arrival_delay"`
	ProgressPercent     *int    `json:"progress_percent"`
	AircraftType        *string `json:"aircraft_type"`
	Registration        *string `json:"registration"`

	ScheduledOut string `json:"scheduled_out"`
	EstimatedOut string `json:"estimated_out"`
	ActualOut    string `json:"actual_out"`
	ScheduledOff string `json:"scheduled_off"`
	EstimatedOff string `json:"estimated_off"`
	ActualOff    string `json:"actual_off"`
	ScheduledOn  string `json:"scheduled_on"`
	EstimatedOn  string `json:"estimated_on"`
	ActualOn     string `json:"actual_on"`
	ScheduledIn  string `json:"scheduled_in"`
	EstimatedIn  string `json:"estimated_in"`
	ActualIn     string `json:"actual_in"`
}

// The best known time for each step: what happened, or else what is expected.

// out is when the plane leaves the gate: the real time if known, or else the estimated or scheduled one.
//
// Returns: the time as AeroAPI sent it, or an empty string.
func (f flight) out() string { return cmp.Or(f.ActualOut, f.EstimatedOut, f.ScheduledOut) }

// off is when the plane takes off: the real time if known, or else the estimated or scheduled one.
//
// Returns: the time as AeroAPI sent it, or an empty string.
func (f flight) off() string { return cmp.Or(f.ActualOff, f.EstimatedOff, f.ScheduledOff) }

// on is when the plane lands: the real time if known, or else the estimated or scheduled one.
//
// Returns: the time as AeroAPI sent it, or an empty string.
func (f flight) on() string { return cmp.Or(f.ActualOn, f.EstimatedOn, f.ScheduledOn) }

// in is when the plane reaches the gate: the real time if known, or else the estimated or scheduled one.
//
// Returns: the time as AeroAPI sent it, or an empty string.
func (f flight) in() string { return cmp.Or(f.ActualIn, f.EstimatedIn, f.ScheduledIn) }

// state says how far along the flight is.
//
// Returns: one of "cancelled", "landed", "enroute" and "scheduled".
func (f flight) state() string {
	switch {
	case f.Cancelled:
		return "cancelled"
	case f.ActualOn != "" || f.ActualIn != "":
		return "landed"
	case f.ActualOff != "":
		return "enroute"
	}
	return "scheduled"
}

type track struct {
	// In statute miles.
	ActualDistance *float64 `json:"actual_distance"`
	Positions      []struct {
		Latitude  float64 `json:"latitude"`
		Longitude float64 `json:"longitude"`
		// In hundreds of feet.
		Altitude    int  `json:"altitude"`
		Groundspeed int  `json:"groundspeed"`
		Heading     *int `json:"heading"`
	} `json:"positions"`
}

// What the app is sent: `FlightStatus` in vuelo/Tickets/FlightStatus.swift.

type position struct {
	Latitude  float64 `json:"latitude"`
	Longitude float64 `json:"longitude"`
	Altitude  int     `json:"altitude"`
	Speed     int     `json:"speed"`
	Heading   *int    `json:"heading"`
}

type status struct {
	Found           bool       `json:"found"`
	State           string     `json:"state"`
	Diverted        bool       `json:"diverted"`
	Gate            *string    `json:"gate"`
	Terminal        *string    `json:"terminal"`
	ArrivalGate     *string    `json:"arrivalGate"`
	ArrivalTerminal *string    `json:"arrivalTerminal"`
	DepartureDelay  *int       `json:"departureDelay"`
	ArrivalDelay    *int       `json:"arrivalDelay"`
	Departs         *string    `json:"departs"`
	Arrives         *string    `json:"arrives"`
	ETA             *string    `json:"eta"`
	Progress        *int       `json:"progress"`
	Aircraft        *string    `json:"aircraft"`
	Tail            *string    `json:"tail"`
	DistanceFlown   *int       `json:"distanceFlown"`
	Positions       []position `json:"positions"`
}

type notFound struct {
	Found bool `json:"found"`
}

type failure struct {
	Error string `json:"error"`
}

// query is the flight asked for.
type query struct {
	Flight string `json:"flight"`
	From   string `json:"from"`
	To     string `json:"to"`
	Date   string `json:"date"`
}

// parseQuery reads what the app asks for.
//
// Parameters:
//   - body: the request's body, as JSON.
//
// Returns: the query, and false if the request is malformed.
func parseQuery(body string) (query, bool) {
	var q query
	if json.Unmarshal([]byte(body), &q) != nil {
		return query{}, false
	}
	ident := identPattern.FindStringSubmatch(strings.ReplaceAll(strings.ToUpper(q.Flight), " ", ""))
	q.From, q.To = strings.ToUpper(q.From), strings.ToUpper(q.To)
	if ident == nil || !airportPattern.MatchString(q.From) || !airportPattern.MatchString(q.To) ||
		!datePattern.MatchString(q.Date) {
		return query{}, false
	}
	q.Flight = ident[1] + ident[2]
	return q, true
}

// clock is a time as shown in a zone, marked Z: the way the app keeps the times printed on a pass.
// Nil if the time isn't known.
//
// Parameters:
//   - text: the time as AeroAPI sent it.
//   - zone: the name of the airport's time zone.
//
// Returns: the time on that zone's clock, or nil.
func clock(text, zone string) *string {
	at, err := time.Parse(time.RFC3339, text)
	if err != nil {
		return nil
	}
	location, err := time.LoadLocation(zone)
	if err != nil {
		location = time.UTC
	}
	shown := at.In(location).Format(clockLayout)
	return &shown
}

// pick finds the flight that leaves on the day asked for, by the clock of its airport.
//
// Parameters:
//   - flights: the flights with that number.
//   - q: what the app asked for.
//
// Returns: the flight, and false if none leaves that day.
func pick(flights []flight, q query) (flight, bool) {
	for _, f := range flights {
		leaves := clock(cmp.Or(f.ScheduledOut, f.ScheduledOff), f.Origin.Timezone)
		if f.Origin.CodeIATA == q.From && f.Destination.CodeIATA == q.To &&
			leaves != nil && strings.HasPrefix(*leaves, q.Date) {
			return f, true
		}
	}
	return flight{}, false
}

// thin keeps at most maxPositions, evenly spread, with the first and the last.
//
// Parameters:
//   - all: the values to choose from, in order.
//
// Returns: the values kept, in the same order.
func thin[T any](all []T) []T {
	if len(all) <= maxPositions {
		return all
	}
	step := float64(len(all)-1) / (maxPositions - 1)
	kept := make([]T, maxPositions)
	for i := range kept {
		kept[i] = all[int(math.RoundToEven(float64(i)*step))]
	}
	return kept
}

// summary puts together what the app shows about a flight.
//
// Parameters:
//   - f: the flight.
//   - t: where it has been.
//
// Returns: the answer for the app, with altitudes in feet and the flown distance in nautical miles.
func summary(f flight, t track) status {
	positions := []position{}
	for _, p := range thin(t.Positions) {
		positions = append(positions, position{p.Latitude, p.Longitude, p.Altitude * 100, p.Groundspeed, p.Heading})
	}
	var flown *int
	if t.ActualDistance != nil {
		miles := int(math.RoundToEven(*t.ActualDistance * nauticalPerStatute))
		flown = &miles
	}
	return status{
		Found:           true,
		State:           f.state(),
		Diverted:        f.Diverted,
		Gate:            f.GateOrigin,
		Terminal:        f.TerminalOrigin,
		ArrivalGate:     f.GateDestination,
		ArrivalTerminal: f.TerminalDestination,
		DepartureDelay:  f.DepartureDelay,
		ArrivalDelay:    f.ArrivalDelay,
		Departs:         clock(cmp.Or(f.out(), f.off()), f.Origin.Timezone),
		Arrives:         clock(cmp.Or(f.in(), f.on()), f.Destination.Timezone),
		ETA:             clock(cmp.Or(f.on(), f.in()), "UTC"),
		Progress:        f.ProgressPercent,
		Aircraft:        f.AircraftType,
		Tail:            f.Registration,
		DistanceFlown:   flown,
		Positions:       positions,
	}
}

// getter fetches a path of AeroAPI into a value.
type getter func(path string, into any) error

// aeroAPI makes the function that asks AeroAPI, which gives up after 12 seconds.
//
// Parameters:
//   - key: the AeroAPI key.
//
// Returns: a getter whose error is an upstreamError.
func aeroAPI(key string) getter {
	client := http.Client{Timeout: 12 * time.Second}
	return func(path string, into any) error {
		request, err := http.NewRequest(http.MethodGet, base+path, nil)
		if err != nil {
			return upstreamError{}
		}
		request.Header.Set("x-apikey", key)
		request.Header.Set("Accept", "application/json")
		response, err := client.Do(request)
		if err != nil {
			return upstreamError{}
		}
		defer response.Body.Close()
		if response.StatusCode != http.StatusOK {
			return upstreamError{response.StatusCode}
		}
		if json.NewDecoder(response.Body).Decode(into) != nil {
			return upstreamError{}
		}
		return nil
	}
}

// lookUp answers with a status, or notFound.
//
// Parameters:
//   - q: what the app asked for.
//   - get: asks AeroAPI.
//
// Returns: the answer for the app, or an error if AeroAPI could not be asked.
func lookUp(q query, get getter) (any, error) {
	var found struct {
		Flights []flight `json:"flights"`
	}
	if err := get("/flights/"+url.PathEscape(q.Flight)+"?ident_type=designator&max_pages=1", &found); err != nil {
		return nil, err
	}
	f, ok := pick(found.Flights, q)
	if !ok {
		return notFound{}, nil
	}
	var t track
	// The track costs extra, and there is none before take-off.
	if state := f.state(); state == "enroute" || state == "landed" {
		// The rest is still worth showing without it.
		if get("/flights/"+url.PathEscape(f.ID)+"/track", &t) != nil {
			t = track{}
		}
	}
	return summary(f, t), nil
}

// Main is what Appwrite runs.
//
// Parameters:
//   - context: the request, and what is needed to answer it.
//
// Returns: the answer for the app.
func Main(context openruntimes.Context) openruntimes.Response {
	return handle(context, aeroAPI)
}

// handle answers one request from the app. The person must be signed in.
//
// Parameters:
//   - context: the request, and what is needed to answer it.
//   - source: makes the getter for an AeroAPI key; tests give their own.
//
// Returns: the flight's status, or the reason there is none.
func handle(context openruntimes.Context, source func(key string) getter) openruntimes.Response {
	fail := func(code int, reason string) openruntimes.Response {
		return context.Res.Json(failure{reason}, context.Res.WithStatusCode(code))
	}
	if context.Req.Headers["x-appwrite-user-id"] == "" {
		return fail(http.StatusUnauthorized, "sign_in")
	}
	key := os.Getenv("AEROAPI_KEY")
	if key == "" {
		return fail(http.StatusNotImplemented, "not_set_up")
	}
	q, ok := parseQuery(context.Req.BodyText())
	if !ok {
		return fail(http.StatusBadRequest, "bad_request")
	}
	answer, err := lookUp(q, source(key))
	if err != nil {
		context.Error(err.Error())
		var upstream upstreamError
		if errors.As(err, &upstream) && upstream.status == http.StatusTooManyRequests {
			return fail(http.StatusTooManyRequests, "upstream")
		}
		return fail(http.StatusBadGateway, "upstream")
	}
	return context.Res.Json(answer)
}
