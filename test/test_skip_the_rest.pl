:- module(test_skip_the_rest, [test_skip_the_rest/0]).
:- use_module(library(plunit)).
:- use_module(library(skip_the_rest)).
:- use_module(library(aggregate)).

test_skip_the_rest :- run_tests([skip_the_rest]).

:- begin_tests(skip_the_rest).

test(sum, true(L == ['Calendly', sum, 120, 'USD', 'Standard'])) :-
    software_cost("calendly", 10, C),
    L = [C.tool, C.answer, C.amount, C.currency, C.plan].
test(cents, true(A =:= 49.9)) :-
    software_cost('Clockify', 10, C), A = C.amount.
test(next_size, true(P == 10)) :-
    software_cost('Clockify', 7, C), P = C.people.
test(no_sum, true([A, X] == [on_request, none])) :-
    software_cost('Zapier', 50, C), A = C.answer,
    ( get_dict(amount, C, X) -> true ; X = none ).
test(free, true(N == 19)) :-
    aggregate_all(count, (software_cost(_, 25, C), get_dict(answer, C, free)), N).
test(all, true(N == 184)) :-
    aggregate_all(count, software(_), N).
test(known, true) :- software('ZAPIER').
test(unknown, fail) :- software('No Such Tool').
test(unknown_error, error(existence_error(software, _))) :-
    software_cost('No Such Tool', 1, _).
test(too_many, error(domain_error(team_size, 51))) :-
    software_cost('Calendly', 51, _).
test(total, true(S-O == ['EUR'-3.99, 'USD'-169.9]-['Zapier'-on_request])) :-
    software_total(['Calendly', 'Clockify', 'Kimai'-1, 'Zapier'-50], 10, S, O).
test(nothing, true(S-O == []-[])) :-
    software_total([], 10, S, O).

:- end_tests(skip_the_rest).
