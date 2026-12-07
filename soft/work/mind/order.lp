% order.lp — правила доводки порядка Infinity Mind для clingo (решение автора 07.12.2026).
% Доводятся только первые шаги мгновенного порядка (mind/order: Smith, WINDOW кусков);
% факты пишет программа (Order.facts):
%   task(id, вес в часах, важность 1..3, род basement | live).
%   before(A, B). — кусок A обязан идти раньше куска B (B.after содержит A).
% Порядок — пары: для каждой пары выбрано, кто раньше (ahead), без треугольников
% (турнир без 3-циклов транзитивен). Стоимость = сумма важность × час готовности:
% по парам вес(A) × важность(B) за каждое «A раньше B» и вес(T) × важность(T) у каждого
% (столько же, сколько у прежних правил с позициями) + 5 за два подвала подряд.
% Ответ — at(id, позиция).

name(T) :- task(T, _, _, _).
{ first(A, B) } :- name(A), name(B), A < B.
ahead(A, B) :- name(A), name(B), A < B, first(A, B).
ahead(B, A) :- name(A), name(B), A < B, not first(A, B).
:- ahead(A, B), ahead(B, C), ahead(C, A).
:- before(A, B), ahead(B, A).

% Соседи: A сразу перед B — между ними никого.
between(A, B) :- ahead(A, C), ahead(C, B).
next(A, B) :- ahead(A, B), not between(A, B).
strain(A, B) :- next(A, B), task(A, _, _, basement), task(B, _, _, basement).

#minimize { W * I, A, B : ahead(A, B), task(A, W, _, _), task(B, _, I, _) }.
#minimize { W * I, T : task(T, W, I, _) }.
#minimize { 5, A, B : strain(A, B) }.

at(T, P + 1) :- name(T), P = #count { A : ahead(A, T) }.
#show at/2.
