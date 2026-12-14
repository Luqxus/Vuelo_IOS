import unittest

import main

FLIGHT = {
    "fa_flight_id": "VLO715-1", "origin": {"code_iata": "LHR", "timezone": "Europe/London"},
    "destination": {"code_iata": "JFK", "timezone": "America/New_York"},
    "scheduled_out": "2026-06-14T09:15:00Z", "scheduled_in": "2026-06-14T17:05:00Z", "gate_origin": "B47",
}


class FlightStatusTests(unittest.TestCase):
    def test_leading_zeros_are_dropped(self):
        body = {"flight": "vl 0715", "from": "lhr", "to": "jfk", "date": "2026-06-14"}
        self.assertEqual(main.parse_request(body), ("VL715", "LHR", "JFK", "2026-06-14"))

    def test_anything_else_is_refused(self):
        for flight in ("", "VL/../715", "715"):
            body = {"flight": flight, "from": "LHR", "to": "JFK", "date": "2026-06-14"}
            self.assertIsNone(main.parse_request(body), flight)

    def test_times_are_each_airports_clock_and_no_track_is_bought_before_take_off(self):
        paths = []

        def get(path, key):
            paths.append(path)
            return {"flights": [FLIGHT]}

        result = main.look_up(("VL715", "LHR", "JFK", "2026-06-14"), "k", get)
        self.assertEqual(result["departs"], "2026-06-14T10:15:00Z")
        self.assertEqual(result["arrives"], "2026-06-14T13:05:00Z")
        self.assertEqual(result["state"], "scheduled")
        self.assertEqual(len(paths), 1)

    def test_in_the_air_the_track_is_given_in_feet_and_nautical_miles(self):
        flying = dict(FLIGHT, actual_off="2026-06-14T09:30:00Z")
        point = {"latitude": 51, "longitude": -1, "altitude": 370, "groundspeed": 488, "heading": 280}

        def get(path, key):
            if path.endswith("/track"):
                return {"actual_distance": 1000, "positions": [point] * 500}
            return {"flights": [flying]}

        result = main.look_up(("VL715", "LHR", "JFK", "2026-06-14"), "k", get)
        self.assertEqual(result["state"], "enroute")
        self.assertEqual(result["positions"][0]["altitude"], 37000)
        self.assertEqual(len(result["positions"]), main.MAX_POSITIONS)
        self.assertEqual(result["distanceFlown"], 869)

    def test_another_days_flight_is_not_matched(self):
        result = main.look_up(("VL715", "LHR", "JFK", "2026-06-15"), "k", lambda *_: {"flights": [FLIGHT]})
        self.assertEqual(result, {"found": False})


if __name__ == "__main__":
    unittest.main()
