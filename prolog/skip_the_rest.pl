/*  What online software costs a team, with sources.

    Copyright (c) 2026, Skip The Rest <https://skiptherest.com>
    License: MIT, see LICENSE. The data in team-costs-2026-12.csv is
    under CC BY 4.0: name Skip The Rest when you use it.
*/

:- module(skip_the_rest,
          [ software/1,                 % ?Tool
            software_cost/3,            % ?Tool, +People, -Cost
            software_total/4            % +Tools, +People, -Sums, -Open
          ]).
:- autoload(library(aggregate), [aggregate_all/3]).
:- autoload(library(csv), [csv_read_file/3]).
:- autoload(library(error), [must_be/2, existence_error/2, domain_error/2]).
:- autoload(library(lists), [member/2, append/2]).
:- autoload(library(pairs), [group_pairs_by_key/2]).

/** <module> What online software costs a team

The prices are facts with a date: 184 tools for teams of 1, 5, 10, 25 and
50 people, read from the makers' own pages between 24 and 29 December
2026. Nothing here goes online, so a query gives the same answer next
year. For the prices of today see
https://skiptherest.com/guides/free-plans

    ?- software_cost('Calendly', 10, C).
    ?- software_cost(Tool, 25, C), C.answer == free.
    ?- software_total(['Calendly', 'Clockify'], 10, Sums, Open).
*/

:- dynamic price/9, name/2.
:- volatile price/9, name/2.

:- multifile user:file_search_path/2.
:- prolog_load_context(directory, Dir),
   asserta(user:file_search_path(skip_the_rest_data, Dir)).

%!  load_prices is det.
%
%   Read the CSV file at the first question.

load_prices :-
    price(_, _, _, _, _, _, _, _, _),
    !.
load_prices :-
    with_mutex(skip_the_rest, load_prices_).

load_prices_ :-
    price(_, _, _, _, _, _, _, _, _),
    !.
load_prices_ :-
    absolute_file_name(skip_the_rest_data('team-costs-2026-12.csv'), File,
                       [access(read)]),
    csv_read_file(File, [_Head|Rows], [convert(false)]),
    forall(member(row(Tool, _Site, People0, Answer0, Amount0, Currency,
                      Plan, Source, Seen), Rows),
           ( atom_number(People0, People),
             answer(Answer0, Answer),
             cents(Amount0, Cents),
             downcase_atom(Tool, Key),
             assertz(price(Key, People, Tool, Answer, Cents, Currency,
                           Plan, Source, Seen)),
             (   name(Key, _)
             ->  true
             ;   assertz(name(Key, Tool))
             )
           )).

answer('at most', at_most) :- !.
answer('by use', by_use) :- !.
answer('on request', on_request) :- !.
answer('not known', not_known) :- !.
answer('not sold', not_sold) :- !.
answer(Answer, Answer).

cents('', none) :- !.
cents(Atom, Cents) :-
    atom_number(Atom, Number),
    Cents is round(Number*100).

amount(Cents, Amount) :-
    (   0 is Cents mod 100
    ->  Amount is Cents//100
    ;   Amount is Cents/100.0
    ).

%!  software(?Tool) is nondet.
%
%   True when the data has prices of Tool. Bound, capitals don't matter.

software(Tool) :-
    load_prices,
    (   var(Tool)
    ->  name(_, Tool)
    ;   downcase_atom(Tool, Key),
        name(Key, _),
        !
    ).

%!  software_cost(?Tool, +People, -Cost:dict) is nondet.
%
%   What Tool costs a team of People for a month. Cost is a dict:
%
%     - tool, people
%       A size between those in the data gets the answer of the next size
%       up, and `people` says which one that is.
%     - answer
%       `sum`: the cheapest plan that covers that many people, paid by the
%       month. `at_most`: the sum is right, but a cheaper plan of the same
%       maker may do as well. `free`: a plan that costs nothing covers
%       them. And without a sum: `by_use`, `on_request`, `not_known` and
%       `not_sold`.
%     - amount, currency
%       Only there when there is a sum. `currency` is `'USD'` or `'EUR'`.
%     - plan, source, seen
%       The plan, the maker's page and the day the price was seen there.
%       Left out when there is none.
%
%   Leaves out use, add-ons, taxes and discounts.
%
%   @error existence_error(software, Tool) if Tool isn't in the data.
%   @error domain_error(team_size, People) if People is over 50.

software_cost(Tool, People, Cost) :-
    team_size(People, Size),
    load_prices,
    (   var(Tool)
    ->  price(_, Size, Tool, Answer, Cents, Currency, Plan, Source, Seen),
        Name = Tool
    ;   downcase_atom(Tool, Key),
        (   price(Key, Size, Name, Answer, Cents, Currency, Plan, Source, Seen)
        ->  true
        ;   existence_error(software, Tool)
        )
    ),
    (   memberchk(Answer, [sum, at_most])
    ->  amount(Cents, Amount),
        Sum = [amount-Amount, currency-Currency]
    ;   Answer == free
    ->  Sum = [amount-0]
    ;   Sum = []
    ),
    findall(K-V, ( member(K-V, [plan-Plan, source-Source, seen-Seen]),
                   V \== '' ), Rest),
    append([[tool-Name, people-Size, answer-Answer], Sum, Rest], Pairs),
    dict_pairs(Cost, software_cost, Pairs).

team_size(People, Size) :-
    must_be(positive_integer, People),
    (   member(Size, [1, 5, 10, 25, 50]),
        Size >= People
    ->  true
    ;   domain_error(team_size, People)
    ).

%!  software_total(+Tools, +People, -Sums, -Open) is det.
%
%   Add up what Tools cost a month. A tool can have a size of its own, as
%   `'Help Scout'-2`. Sums is a list of Currency-Amount: dollars and euros
%   are never converted. Open lists the tools without a sum, as
%   Tool-Answer.

software_total(Tools, People, Sums, Open) :-
    findall(Cost,
            ( member(Item, Tools),
              (   nonvar(Item), Item = Tool-Size
              ->  true
              ;   Tool = Item, Size = People
              ),
              must_be(nonvar, Tool),
              software_cost(Tool, Size, Cost)
            ), Costs),
    findall(Currency-Cents,
            ( member(Cost, Costs),
              get_dict(currency, Cost, Currency),
              get_dict(amount, Cost, Amount),
              Cents is round(Amount*100)
            ), Pairs0),
    keysort(Pairs0, Pairs),
    group_pairs_by_key(Pairs, Groups),
    findall(Currency-Amount,
            ( member(Currency-List, Groups),
              aggregate_all(sum(C), member(C, List), Cents),
              amount(Cents, Amount)
            ), Sums),
    findall(Tool-Answer,
            ( member(Cost, Costs),
              \+ get_dict(amount, Cost, _),
              get_dict(tool, Cost, Tool),
              get_dict(answer, Cost, Answer)
            ), Open).
