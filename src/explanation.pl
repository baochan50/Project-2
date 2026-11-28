% ==============================================================================
% File: src/explanation.pl
% Mo ta: Kiem tra chu trinh do thi tien quyet (ugraphs) va Meta-Interpreter
%        sinh cay chung minh (Proof Engine) co giai thich chi tiet 5 muc.
%        - Dung term_expansion bat ten bien goc (S, C, M, P, A...) tu rules.pl.
%        - Doi ten bien nhat quan theo buoc (S_1, M_1...) va giu dung chia se bien.
%        - Truyen ten bien cha xuong buoc Fact de Theta hien thi dung ten bien.
% ==============================================================================

:- use_module(library(ugraphs)).
:- use_module(library(lists)).

:- dynamic rule_src/3.

% Bat nguon va ten bien that cua moi rule khi nap rules.pl
% (Luu y: explanation.pl phai duoc nap TRUOC rules.pl trong main.pl)
user:term_expansion((Head :- (rid(Id), Body)), _) :-
    prolog_load_context(variable_names, Names),
    upcase_atom(Id, UId),
    assertz(rule_src(UId, (Head :- (rid(Id), Body)), Names)),
    fail.

% ==============================================================================
% PHAN 1: KIEM TRA CHU TRINH DO THI TIEN QUYET
% ==============================================================================

check_kb_acyclic :-
    findall(C-P, requires(C, P), Edges),
    check_acyclic(Edges).

check_acyclic(Edges) :-
    vertices_edges_to_ugraph([], Edges, Graph),
    (   top_sort(Graph, _)
    ->  true
    ;   throw(cycle_detected)
    ).

% ==============================================================================
% PHAN 2: META-INTERPRETER SINH PROOF (prove_query/2 & prove/5)
% ==============================================================================

% prove_query(+Goal, -Proof)
prove_query(Goal, Proof) :-
    prove(Goal, [], 0, [], Proof).

% prove(+Goal, +Ancestors, +Depth, +VarContext, -Proof)
% VarContext: Danh sach [Var-VarNameAtom, ...] cua cac bien dang mo tu rule cha,
%             giup buoc Fact biet duoc ten bien (vd M_1) khi hop nhat.
prove(Goal, Ancestors, Depth, VarContext, Proof) :-
    % 1. Kiem tra tinh hop le cua Goal va gioi han do sau / vong lap
    (   \+ callable(Goal)
    ->  throw(error(type_error(callable, Goal), _))
    ;   true
    ),
    functor(Goal, Functor, Arity),
    (   \+ predicate_property(Goal, defined)
    ->  throw(error(existence_error(procedure, Functor/Arity), _))
    ;   true
    ),
    (   Depth > 100
    ->  throw(depth_limit_exceeded)
    ;   true
    ),
    (   member(Anc, Ancestors), Goal =@= Anc
    ->  throw(loop_detected)
    ;   true
    ),

    % Luu trang thai Goal truoc khi hop nhat de tinh Theta cho Fact
    copy_term(Goal-VarContext, GoalBefore-ContextBefore),

    % 2. Thu chung minh bang Fact (clause(Goal, true))
    (   clause(Goal, true),
        (   fact_id(RawId, Goal)
        ->  upcase_atom(RawId, FactId)
        ;   FactId = 'FACT_UNKNOWN'
        ),
        compute_fact_theta(GoalBefore, Goal, ContextBefore, ThetaFact),
        Proof = proof(Goal, fact(FactId), ThetaFact, ThetaFact, [], [])

    % 3. Thu chung minh bang Rule (clause(Goal, Body) voi Body \== true)
    ;   functor(HeadTemplate, Functor, Arity),
        findall(clause_item(HeadTemplate, BodyTemplate),
                (clause(HeadTemplate, BodyTemplate), BodyTemplate \== true),
                Clauses),
        Clauses \= [],
        NextDepth is Depth + 1,
        try_clauses(Clauses, Goal, [GoalBefore|Ancestors], NextDepth, VarContext, [], Proof)
    ).

% try_clauses(+Clauses, +Goal, +Ancestors, +Depth, +ParentContext, +FailedAcc, -Proof)
try_clauses([clause_item(HeadT, BodyT)|Rest], Goal, Ancestors, Depth, ParentContext, FailedAcc, Proof) :-
    copy_term(HeadT-BodyT, HeadProbe-BodyProbe),
    extract_rule_id_and_subgoals(BodyProbe, RuleId, _),

    % Lay ban sao sach tu rule_src/3 kem danh sach Names=(OrigName=Var) that tu rules.pl
    (   rule_src(RuleId, (SrcHead :- (rid(_), SrcBody)), RawNames)
    ->  Head = SrcHead,
        conj_to_list(SrcBody, Subgoals),
        build_var_mappings(RawNames, Depth, OrigPairs, RenamedPairs)
    ;   % Fallback neu rule khong nam trong rule_src/3
        Head = HeadProbe,
        conj_to_list(BodyProbe, Subgoals),
        term_variables(Head-Subgoals, Vars),
        build_fallback_mappings(Vars, 1, Depth, OrigPairs, RenamedPairs)
    ),

    % Render chuoi Rule goc va Rule da doi ten bang MOT lan ~W duy nhat (giu chia se bien)
    render_rule_text(Head, Subgoals, OrigPairs, OrigRuleStr),
    render_rule_text(Head, Subgoals, RenamedPairs, RenamedRuleStr),

    % Danh sach cap (RenamedNameAtom-ActualVar) de chup Theta dau & Theta day du
    pairs_to_context(RenamedPairs, RuleVarContext),
    append(RuleVarContext, ParentContext, CombinedContext),

    % Thu hop nhat Goal voi Head va chung minh tuan tu cac Subgoals
    (   Goal = Head,
        capture_theta(RuleVarContext, ThetaInit),
        prove_subgoals(Subgoals, Ancestors, Depth, CombinedContext, SubProofs)
    ->  capture_theta(RuleVarContext, ThetaFull),
        reverse(FailedAcc, FailedBranches),
        Proof = proof(Goal, rule(RuleId, OrigRuleStr, RenamedRuleStr),
                      ThetaInit, ThetaFull, FailedBranches, SubProofs)
    ;   % Rule nay that bai -> chuan doan nhanh that bai
        diagnose_failed_rule(Goal, HeadT, BodyT, RuleId, Ancestors, Depth, ParentContext, FailInfo),
        (   FailInfo = none
        ->  NewFailedAcc = FailedAcc
        ;   NewFailedAcc = [FailInfo|FailedAcc]
        ),
        try_clauses(Rest, Goal, Ancestors, Depth, ParentContext, NewFailedAcc, Proof)
    ).

extract_rule_id_and_subgoals(Body, RuleId, Subgoals) :-
    conj_to_list(Body, GoalsList),
    (   GoalsList = [rid(RawId)|Rest]
    ->  upcase_atom(RawId, RuleId),
        Subgoals = Rest
    ;   RuleId = 'RULE_UNKNOWN',
        Subgoals = GoalsList
    ).

conj_to_list((A, B), [A|Rest]) :- !, conj_to_list(B, Rest).
conj_to_list(true, []) :- !.
conj_to_list(A, [A]).

prove_subgoals([], _, _, _, []).
prove_subgoals([SG|Rest], Ancestors, Depth, VarContext, [P|PRest]) :-
    prove(SG, Ancestors, Depth, VarContext, P),
    prove_subgoals(Rest, Ancestors, Depth, VarContext, PRest).

% ==============================================================================
% PHAN 3: CHUAN DOAN NHANH THAT BAI (PHUC VU Q05: P22 THAT BAI -> P23 THANH CONG)
% ==============================================================================

diagnose_failed_rule(Goal, HeadT, BodyT, RuleId, Ancestors, Depth, VarContext, FailInfo) :-
    copy_term(HeadT-BodyT, Head-Body),
    (   Goal = Head
    ->  extract_rule_id_and_subgoals(Body, _, Subgoals),
        find_first_failing_subgoal(Subgoals, Ancestors, Depth, VarContext, [], PassedStrs, FailedSG),
        FailInfo = failed_branch(RuleId, PassedStrs, FailedSG)
    ;   FailInfo = none
    ).

find_first_failing_subgoal([], _, _, _, Acc, PassedStrs, 'unknown') :-
    reverse(Acc, PassedStrs).
find_first_failing_subgoal([SG|Rest], Ancestors, Depth, VarContext, Acc, PassedStrs, FailedSG) :-
    (   prove(SG, Ancestors, Depth, VarContext, SubProof)
    ->  SubProof = proof(SG, Source, _, _, _, _),
        source_short_label(Source, SrcLabel),
        term_to_clean_string(SG, SGStr),
        format(string(Item), '~w dat (~w)', [SGStr, SrcLabel]),
        find_first_failing_subgoal(Rest, Ancestors, Depth, VarContext, [Item|Acc], PassedStrs, FailedSG)
    ;   find_deep_failing_leaf(SG, Ancestors, Depth, VarContext, LeafPassed, DeepFailedSG),
        append(Acc, LeafPassed, AllPassed),
        reverse(AllPassed, PassedStrs),
        FailedSG = DeepFailedSG
    ).

find_deep_failing_leaf(SG, Ancestors, Depth, VarContext, LeafPassed, DeepFailedSG) :-
    functor(SG, F, A),
    functor(HT, F, A),
    clause(HT, BT),
    BT \== true,
    copy_term(HT-BT, H-B),
    SG = H,
    !,
    extract_rule_id_and_subgoals(B, _, InnerSubgoals),
    NextDepth is Depth + 1,
    find_first_failing_subgoal(InnerSubgoals, [SG|Ancestors], NextDepth, VarContext, [], RevLeafPassed, DeepFailedSG),
    reverse(RevLeafPassed, LeafPassed).
find_deep_failing_leaf(SG, _, _, _, [], FailedSG) :-
    term_to_clean_string(SG, FailedSG).

source_short_label(fact(Id), Id).
source_short_label(rule(Id, _, _), Id).

% ==============================================================================
% PHAN 4: XU LY TEN BIEN TU NGUON RULES.PL & TINH PHEP THE THETA
% ==============================================================================

% Chuyen danh sach RawNames = ['S'=Var, ...] thanh 2 danh sach:
%   - OrigPairs:    ['S'=Var, ...]
%   - RenamedPairs: ['S_1'=Var, ...] (voi Suffix = Depth)
build_var_mappings([], _, [], []).
build_var_mappings([OrigName=Var|Rest], Suffix, [OrigName=Var|ORest], [RenName=Var|RRest]) :-
    format(atom(RenName), '~w_~w', [OrigName, Suffix]),
    build_var_mappings(Rest, Suffix, ORest, RRest).

build_fallback_mappings([], _, _, [], []).
build_fallback_mappings([V|Vs], Idx, Suffix, [OrigName=V|ORest], [RenName=V|RRest]) :-
    format(atom(OrigName), 'V~w', [Idx]),
    format(atom(RenName), 'V~w_~w', [Idx, Suffix]),
    NextIdx is Idx + 1,
    build_fallback_mappings(Vs, NextIdx, Suffix, ORest, RRest).

pairs_to_context([], []).
pairs_to_context([Name=Var|Rest], [Var-Name|CRest]) :-
    pairs_to_context(Rest, CRest).

% Render toan bo (Head :- Body) trong MOT ban sao duy nhat va MOT lan ~W,
% dam bao bien chia se giu nguyen ten (vd priority_recommend(S_1,C_1) :- recommended(S_1,C_1), ...)
render_rule_text(Head, Subgoals, NameVarPairs, RuleStr) :-
    copy_term(Head-Subgoals-NameVarPairs, HCopy-SCopy-PairsCopy),
    bind_dollar_vars(PairsCopy),
    numbervars(HCopy-SCopy, 0, _, [singletons(true)]),
    (   SCopy == []
    ->  format(string(RuleStr), '~W', [HCopy, [numbervars(true), quoted(false)]])
    ;   list_to_conj(SCopy, BodyTerm),
        format(string(RuleStr), '~W :- ~W', [HCopy, [numbervars(true), quoted(false)],
                                             BodyTerm, [numbervars(true), quoted(false)]])
    ).

bind_dollar_vars([]).
bind_dollar_vars([Name=Var|Rest]) :-
    (   var(Var)
    ->  Var = '$VAR'(Name)
    ;   true
    ),
    bind_dollar_vars(Rest).

list_to_conj([X], X) :- !.
list_to_conj([X|Xs], (X, Rest)) :-
    list_to_conj(Xs, Rest).

% Chup gia tri cac bien cua rule hien tai da duoc gan tai thoi diem hien tai
capture_theta(RuleVarContext, ThetaList) :-
    findall(Name-ValStr,
            (   member(Var-Name, RuleVarContext),
                nonvar(Var),
                term_to_clean_string(Var, ValStr)
            ),
            ThetaList).

% Tinh Theta cho buoc Fact:
% - Uu tien lay ten bien tu ContextBefore (truyen tu rule cha xuong, vd M_1/tri_tue_nhan_tao)
% - Neu khong co trong ContextBefore (query goc chua bien), dung ten vi tri ArgN
compute_fact_theta(GoalBefore, GoalAfter, ContextBefore, ThetaList) :-
    term_variables(GoalBefore, VarsBefore),
    (   VarsBefore == []
    ->  ThetaList = []
    ;   GoalBefore =.. [_|ArgsB],
        GoalAfter  =.. [_|ArgsA],
        extract_fact_bindings(ArgsB, ArgsA, ContextBefore, 1, RawTheta),
        remove_duplicate_theta(RawTheta, ThetaList)
    ).

extract_fact_bindings([], [], _, _, []).
extract_fact_bindings([B|Bs], [A|As], ContextBefore, Idx, Out) :-
    (   var(B), nonvar(A)
    ->  (   lookup_var_in_context(B, ContextBefore, VarName)
        ->  true
        ;   format(atom(VarName), 'Arg~w', [Idx])
        ),
        term_to_clean_string(A, AStr),
        Out = [VarName-AStr|Rest]
    ;   Out = Rest
    ),
    NextIdx is Idx + 1,
    extract_fact_bindings(Bs, As, ContextBefore, NextIdx, Rest).

lookup_var_in_context(TargetVar, [Var-Name|_], Name) :-
    TargetVar == Var, !.
lookup_var_in_context(TargetVar, [_|Rest], Name) :-
    lookup_var_in_context(TargetVar, Rest, Name).

remove_duplicate_theta([], []).
remove_duplicate_theta([K-V|Rest], Out) :-
    (   member(K-V, Rest)
    ->  Out = CleanRest
    ;   Out = [K-V|CleanRest]
    ),
    remove_duplicate_theta(Rest, CleanRest).

% ==============================================================================
% PHAN 5: XUAT PROOF RA FILE / STREAM (CHUAN 5 MUC, THUT LE THEO DO SAU)
% ==============================================================================

write_proof(Stream, Proof) :-
    write_proof_node(Stream, Proof, '1', 0).

% --- Truong hop 1: Nut Fact (in du 5 muc) ---
write_proof_node(Stream, proof(Goal, fact(FactId), ThetaInit, _ThetaFull, _, _), StepLabel, Indent) :-
    make_indent(Indent, Pad),
    term_to_clean_string(Goal, GoalStr),
    format_theta(ThetaInit, ThetaStr),
    format(Stream, '~w[~w] Goal: ~w~n', [Pad, StepLabel, GoalStr]),
    format(Stream, '~w    Fact: ~w~n', [Pad, FactId]),
    format(Stream, '~w    Subgoals: -~n', [Pad]),
    format(Stream, '~w    Theta: ~w~n', [Pad, ThetaStr]),
    format(Stream, '~w    Ket luan: ~w~n', [Pad, GoalStr]).

% --- Truong hop 2: Nut Rule (in du 5 muc + nhanh that bai neu co + de quy subgoals) ---
write_proof_node(Stream, proof(Goal, rule(RuleId, OrigRuleStr, RenamedRuleStr),
                               ThetaInit, ThetaFull, FailedBranches, SubProofs),
                 StepLabel, Indent) :-
    make_indent(Indent, Pad),
    term_to_clean_string(Goal, GoalStr),
    format_theta(ThetaInit, ThetaInitStr),
    format_theta(ThetaFull, ThetaFullStr),

    format(Stream, '~w[~w] Goal: ~w~n', [Pad, StepLabel, GoalStr]),
    write_failed_branches(Stream, Pad, FailedBranches),
    format(Stream, '~w    Rule: ~w~n', [Pad, RuleId]),
    format(Stream, '~w    Rule goc: ~w~n', [Pad, OrigRuleStr]),
    format(Stream, '~w    Rule da doi ten: ~w~n', [Pad, RenamedRuleStr]),
    format(Stream, '~w    Theta dau: ~w   Theta day du: ~w~n', [Pad, ThetaInitStr, ThetaFullStr]),
    write_subgoals_header(Stream, Pad, StepLabel, SubProofs),
    format(Stream, '~w    Ket luan: ~w~n', [Pad, GoalStr]),

    NextIndent is Indent + 4,
    write_subproofs_list(Stream, SubProofs, StepLabel, 1, NextIndent).

write_failed_branches(_, _, []) :- !.
write_failed_branches(Stream, Pad, [failed_branch(RId, PassedList, FailedSG)|Rest]) :-
    (   PassedList == []
    ->  PassedPart = ''
    ;   atomic_list_concat(PassedList, ', ', PJoined),
        format(string(PassedPart), '~w, nhung ', [PJoined])
    ),
    format(Stream, '~w    Nhanh thu truoc that bai: ~w -> ~w~w khong co fact/chung minh duoc -> nhanh that bai.~n',
           [Pad, RId, PassedPart, FailedSG]),
    write_failed_branches(Stream, Pad, Rest).

write_subgoals_header(Stream, Pad, _, []) :- !,
    format(Stream, '~w    Subgoals: -~n', [Pad]).
write_subgoals_header(Stream, Pad, StepLabel, [First|Rest]) :-
    First = proof(G1, _, _, _, _, _),
    term_to_clean_string(G1, G1Str),
    format(Stream, '~w    Subgoals: [~w.1] ~w~n', [Pad, StepLabel, G1Str]),
    write_subgoals_rest(Stream, Pad, StepLabel, 2, Rest).

write_subgoals_rest(_, _, _, _, []).
write_subgoals_rest(Stream, Pad, StepLabel, Idx, [P|Rest]) :-
    P = proof(G, _, _, _, _, _),
    term_to_clean_string(G, GStr),
    format(Stream, '~w              [~w.~w] ~w~n', [Pad, StepLabel, Idx, GStr]),
    NextIdx is Idx + 1,
    write_subgoals_rest(Stream, Pad, StepLabel, NextIdx, Rest).

write_subproofs_list(_, [], _, _, _).
write_subproofs_list(Stream, [P|Rest], ParentLabel, Idx, Indent) :-
    format(atom(ChildLabel), '~w.~w', [ParentLabel, Idx]),
    write_proof_node(Stream, P, ChildLabel, Indent),
    NextIdx is Idx + 1,
    write_subproofs_list(Stream, Rest, ParentLabel, NextIdx, Indent).

% ==============================================================================
% PHAN 6: HAM TIEN ICH DINH DANG CHUOI
% ==============================================================================

make_indent(0, '') :- !.
make_indent(N, Pad) :-
    N > 0,
    length(Spaces, N),
    maplist(=(' '), Spaces),
    atom_chars(Pad, Spaces).

format_theta([], '{}') :- !.
format_theta(Pairs, Str) :-
    maplist(format_pair, Pairs, PairStrs),
    atomic_list_concat(PairStrs, ', ', Inner),
    format(string(Str), '{~w}', [Inner]).

format_pair(K-V, PairStr) :-
    format(string(PairStr), '~w/~w', [K, V]).

term_to_clean_string(Term, Str) :-
    copy_term(Term, Copy),
    numbervars(Copy, 0, _, [singletons(true)]),
    format(string(Str), '~W', [Copy, [numbervars(true), quoted(false)]]).