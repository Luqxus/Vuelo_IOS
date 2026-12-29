# Documenting code

Every function and method says what it does, what each parameter is and what it returns. This covers private and
nested functions too. Leave out the parameters or the return value only when there are none. Initialisers and
properties don't need docs, and neither do tests: their names say what they check.

Say what isn't clear from the name and types, such as units, time zones, what nil means and when it does nothing.

## Swift

With one parameter:

```swift
/// Finds an airport in the list kept on the phone.
///
/// - Parameter code: The airport's IATA code, such as "LHR".
/// - Returns: The airport, or nil if it isn't in the list.
func airport(_ code: String) -> Airport? {
```

With several, use the names the function's body uses, not the labels callers see:

```swift
/// Works out where a card goes in the stack.
///
/// - Parameters:
///   - index: The card's place, from 0 at the top.
///   - open: The place of the open card, or nil if all are closed.
/// - Returns: How far the card's top is from the top of the stack.
static func offset(of index: Int, open: Int?) -> CGFloat {
```

## Go

```go
// pick finds the flight that leaves on the day asked for, by the clock of its airport.
//
// Parameters:
//   - flights: the flights with that number.
//   - q: what the app asked for.
//
// Returns: the flight, and false if none leaves that day.
func pick(flights []flight, q query) (flight, bool) {
```

## Python

```python
def text(name, size, required=True):
    """Describes a text column.

    Args:
        name: The column's name.
        size: The most characters it can hold.
        required: Whether every row must have it.

    Returns:
        The settings Appwrite expects.
    """
```

## Shell

A comment above the function that says what it does and what its arguments are. The hook only checks that there is one.

## The check

The pre-commit hook checks the whole of every file in the commit. Turn it on once in each clone:

```sh
git config core.hooksPath .githooks
```

To check every file in the repo:

```sh
python3 scripts/check-docs.py
```

It can tell that docs are missing, but not that they are wrong. Update them when you change what a function does.
