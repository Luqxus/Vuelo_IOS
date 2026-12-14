"""Looks a flight up in FlightAware's AeroAPI for the Vuelo app.

The API key is billed per lookup, so it stays here and never goes in the app. Variables:
  AEROAPI_KEY       the key (mark it secret)
  ALLOWED_USER_IDS  comma-separated user IDs who may look flights up, or * for anyone signed in
"""
import json
import os
import re
import urllib.error
import urllib.parse
import urllib.request
from datetime import datetime, timezone
from zoneinfo import ZoneInfo

BASE = "https://aeroapi.flightaware.com/aeroapi"
NAUTICAL_PER_STATUTE = 0.868976
MAX_POSITIONS = 120


class Upstream(Exception):
    def __init__(self, status):
        super().__init__(f"AeroAPI answered {status}")
        self.status = status


def fetch(path, key):
    request = urllib.request.Request(BASE + path, headers={"x-apikey": key, "Accept": "application/json"})
    try:
        with urllib.request.urlopen(request, timeout=12) as response:
            return json.load(response)
    except urllib.error.HTTPError as error:
        raise Upstream(error.code) from None
    except (urllib.error.URLError, TimeoutError, ValueError):
        raise Upstream(0) from None


def parse_request(body):
    """The flight asked for, or None if the request is malformed."""
    try:
        ident = str(body["flight"]).upper().replace(" ", "")
        origin, destination, date = str(body["from"]).upper(), str(body["to"]).upper(), str(body["date"])
    except (KeyError, TypeError):
        return None
    # An airline code, then the number without the leading zeros some barcodes keep.
    match = re.fullmatch(r"([A-Z]{3}|[A-Z][A-Z0-9]|[0-9][A-Z])0*([0-9]{1,4}[A-Z]?)", ident)
    if not match or not re.fullmatch(r"[A-Z]{3}", origin) or not re.fullmatch(r"[A-Z]{3}", destination):
        return None
    if not re.fullmatch(r"\d{4}-\d{2}-\d{2}", date):
        return None
    return match.group(1) + match.group(2), origin, destination, date


def instant(text):
    return datetime.fromisoformat(text.replace("Z", "+00:00")) if text else None


def wall_clock(text, airport):
    """The airport's own clock, marked Z: the way the app keeps the times printed on a pass."""
    time = instant(text)
    if not time:
        return None
    zone = ZoneInfo(airport.get("timezone") or "UTC")
    return time.astimezone(zone).strftime("%Y-%m-%dT%H:%M:%SZ")


def best(flight, kind):
    return flight.get("actual_" + kind) or flight.get("estimated_" + kind) or flight.get("scheduled_" + kind)


def pick(flights, origin, destination, date):
    for flight in flights:
        start = flight.get("origin") or {}
        end = flight.get("destination") or {}
        scheduled = flight.get("scheduled_out") or flight.get("scheduled_off")
        if (start.get("code_iata") == origin and end.get("code_iata") == destination
                and (wall_clock(scheduled, start) or "").startswith(date)):
            return flight
    return None


def thin(positions):
    if len(positions) <= MAX_POSITIONS:
        return positions
    step = (len(positions) - 1) / (MAX_POSITIONS - 1)
    return [positions[round(i * step)] for i in range(MAX_POSITIONS)]


def state(flight):
    if flight.get("cancelled"):
        return "cancelled"
    if flight.get("actual_on") or flight.get("actual_in"):
        return "landed"
    if flight.get("actual_off"):
        return "enroute"
    return "scheduled"


def summary(flight, track):
    start, end = flight.get("origin") or {}, flight.get("destination") or {}
    positions = [
        {
            "latitude": point["latitude"],
            "longitude": point["longitude"],
            # AeroAPI gives altitude in hundreds of feet.
            "altitude": (point.get("altitude") or 0) * 100,
            "speed": point.get("groundspeed") or 0,
            "heading": point.get("heading"),
        }
        for point in thin(track.get("positions") or [])
    ]
    flown = track.get("actual_distance")
    arrival = instant(best(flight, "on") or best(flight, "in"))
    return {
        "found": True,
        "state": state(flight),
        "diverted": bool(flight.get("diverted")),
        "gate": flight.get("gate_origin"),
        "terminal": flight.get("terminal_origin"),
        "arrivalGate": flight.get("gate_destination"),
        "arrivalTerminal": flight.get("terminal_destination"),
        "departureDelay": flight.get("departure_delay"),
        "arrivalDelay": flight.get("arrival_delay"),
        "departs": wall_clock(best(flight, "out") or best(flight, "off"), start),
        "arrives": wall_clock(best(flight, "in") or best(flight, "on"), end),
        "eta": arrival.astimezone(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ") if arrival else None,
        "progress": flight.get("progress_percent"),
        "aircraft": flight.get("aircraft_type"),
        "tail": flight.get("registration"),
        "distanceFlown": round(flown * NAUTICAL_PER_STATUTE) if flown is not None else None,
        "positions": positions,
    }


def look_up(request, key, get=fetch):
    ident, origin, destination, date = request
    found = get(f"/flights/{urllib.parse.quote(ident)}?ident_type=designator&max_pages=1", key)
    flight = pick(found.get("flights") or [], origin, destination, date)
    if not flight:
        return {"found": False}
    track = {}
    # The track costs extra, and there is none before take-off.
    if state(flight) in ("enroute", "landed"):
        try:
            track = get(f"/flights/{urllib.parse.quote(flight['fa_flight_id'])}/track", key)
        except Upstream:
            pass
    return summary(flight, track)


def main(context):
    user = context.req.headers.get("x-appwrite-user-id")
    allowed = [item.strip() for item in os.environ.get("ALLOWED_USER_IDS", "").split(",") if item.strip()]
    if not user:
        return context.res.json({"error": "sign_in"}, 401)
    if "*" not in allowed and user not in allowed:
        return context.res.json({"error": "not_allowed"}, 403)
    key = os.environ.get("AEROAPI_KEY")
    if not key:
        return context.res.json({"error": "not_set_up"}, 501)
    try:
        request = parse_request(json.loads(context.req.body_text or ""))
    except ValueError:
        request = None
    if not request:
        return context.res.json({"error": "bad_request"}, 400)
    try:
        return context.res.json(look_up(request, key))
    except Upstream as error:
        context.error(str(error))
        return context.res.json({"error": "upstream"}, 429 if error.status == 429 else 502)
