# skip_the_rest

What online software costs a team, as facts for [SWI-Prolog](https://www.swi-prolog.org/). Each price comes with the page of the maker that shows it and the day it was seen there.

```prolog
?- pack_install(skip_the_rest).

?- use_module(library(skip_the_rest)).

% What does one tool cost ten people?
?- software_cost('Calendly', 10, C).

% Which tools have a free plan that covers 25 people?
?- software_cost(Tool, 25, C), C.answer == free.

% And a whole list, with two people for one of them
?- software_total(['Calendly', 'Clockify', 'Help Scout'-2], 10, Sums, Open).
Sums = ['USD'-169.9],
Open = [].
```

The data is one dated file: 184 tools for teams of 1, 5, 10, 25 and 50 people, prices read between 24 and 29 December 2026. Nothing goes online, so a program gives the same answer next year. The prices of today are at [skiptherest.com/guides/free-plans](https://skiptherest.com/guides/free-plans).

## Predicates

- `software(?Tool)`: the names in the data. Capitals don't matter.
- `software_cost(?Tool, +People, -Cost)`: a dict with `tool`, `people`, `answer`, and where there is one `amount`, `currency`, `plan`, `source` and `seen`. A size between those in the data gets the answer of the next size up.
- `software_total(+Tools, +People, -Sums, -Open)`: the sum for each currency, and the tools without a price. Dollars and euros are never converted.

`answer` is one of these:

- `sum`: the cheapest plan that covers that many people, paid by the month. For a few tools only a price for a year at once was found, and then it is a twelfth of that
- `at_most`: the sum is right, but a cheaper plan of the same maker may do as well
- `free`: a plan that costs nothing covers that many people. A trial doesn't count
- `by_use`, `on_request`, `not_known`, `not_sold`: there is no sum

A sum covers people only: no extra use, add-ons, taxes or discounts. [How the prices are read and checked](https://skiptherest.com/how-we-check).

## License

The code is under the MIT license. The data, `prolog/team-costs-2026-12.csv`, is under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/): name Skip The Rest when you use it. An AI agent helped to write this pack.
