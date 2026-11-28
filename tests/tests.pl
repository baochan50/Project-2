% ==============================================================================
% File: tests/tests.pl
% Mo ta: Bo kiem thu tu dong su dung library(plunit) cho Du an 2 (V1).
% Cach chay: swipl -q -s tests/tests.pl -g run_tests -t halt
% ==============================================================================

:- use_module(library(plunit)).
:- use_module(library(filesex)).

% Nap he thong chinh vao module user bang duong dan tuong doi tu thu muc tests/
:- user:consult('../src/main').

% Dam bao thu muc results/ ton tai khi run_query/3 ghi file proof tam thoi
:- initialization(make_directory_path('results')).

% Ham ho tro dem so nut ap dung rule trong cay Proof
count_rule_applications(proof(_, fact(_), _, _, _, []), 0) :- !.
count_rule_applications(proof(_, rule(_, _, _), _, _, _, SubProofs), Total) :-
    maplist(count_rule_applications, SubProofs, SubCounts),
    sum_list(SubCounts, SubSum),
    Total is 1 + SubSum.

:- begin_tests(course_advising_v1).

% ------------------------------------------------------------------------------
% NHOM 1: KIEM THU CAC QUERY DE BAI (Q01 - Q10)
% ------------------------------------------------------------------------------

test(q01_ground_provable) :-
    user:query(q01, Text),
    user:run_query(q01, Text, outcome('Q01', "eligible(an,tri_tue_nhan_tao)", '-', 'PROVABLE', 'proof_q01.txt')).

test(q03_priority_recommend_at_least_3_rules) :-
    user:query(q03, Text),
    user:run_query(q03, Text, outcome('Q03', "priority_recommend(an,tri_tue_nhan_tao)", '-', 'PROVABLE', 'proof_q03.txt')),
    user:prove_query(priority_recommend(an, tri_tue_nhan_tao), Proof),
    count_rule_applications(Proof, RuleCount),
    assertion(RuleCount >= 3).

test(q04_transitive_prerequisite) :-
    user:query(q04, Text),
    user:run_query(q04, Text, outcome('Q04', "prerequisite(lap_trinh,do_an_ai)", '-', 'PROVABLE', 'proof_q04.txt')).

test(q05_candidate_p22_fails_then_p23_succeeds) :-
    user:query(q05, Text),
    user:run_query(q05, Text, outcome('Q05', "candidate(binh,khai_pha_du_lieu)", '-', 'PROVABLE', 'proof_q05.txt')),
    user:prove_query(candidate(binh, khai_pha_du_lieu), Proof),
    Proof = proof(_, rule('P23', _, _), _, _, FailedBranches, _),
    assertion(member(failed_branch('P22', _, "interested(binh,data)"), FailedBranches)).

test(q06_ground_not_provable) :-
    user:query(q06, Text),
    user:run_query(q06, Text, outcome('Q06', "eligible(chi,cau_truc_du_lieu)", '-', 'NOT_PROVABLE', '-')).

test(q07_recommended_not_provable) :-
    user:query(q07, Text),
    user:run_query(q07, Text, outcome('Q07', "recommended(binh,khai_pha_du_lieu)", '-', 'NOT_PROVABLE', '-')).

test(q09_variable_eligible_dung_5_bindings) :-
    user:query(q09, Text),
    user:run_query(q09, Text, outcome('Q09', "eligible(dung,Course)", BindingsStr, 'PROVABLE', 'proof_q09.txt')),
    assertion(BindingsStr == "Course=[cau_truc_du_lieu, hoc_sau, khai_pha_du_lieu, tri_tue_nhan_tao, xac_suat]").

test(q10_variable_prerequisite_do_an_ai_6_bindings) :-
    user:query(q10, Text),
    user:run_query(q10, Text, outcome('Q10', "prerequisite(P,do_an_ai)", BindingsStr, 'PROVABLE', 'proof_q10.txt')),
    assertion(BindingsStr == "P=[cau_truc_du_lieu, khai_pha_du_lieu, lap_trinh, toan_roi_rac, tri_tue_nhan_tao, xac_suat]").

% ------------------------------------------------------------------------------
% NHOM 2: KIEM THU CAC QUERY TU THIET KE (SQ01 - SQ05)
% ------------------------------------------------------------------------------

test(sq01_ha_eligible_hoc_sau) :-
    user:query(sq01, Text),
    user:run_query(sq01, Text, outcome('SQ01', "eligible(ha,hoc_sau)", '-', 'PROVABLE', 'proof_sq01.txt')).

test(sq02_ha_priority_recommend_hoc_sau) :-
    user:query(sq02, Text),
    user:run_query(sq02, Text, outcome('SQ02', "priority_recommend(ha,hoc_sau)", '-', 'PROVABLE', 'proof_sq02.txt')).

test(sq03_an_not_eligible_do_an_ai) :-
    user:query(sq03, Text),
    user:run_query(sq03, Text, outcome('SQ03', "eligible(an,do_an_ai)", '-', 'NOT_PROVABLE', '-')).

test(sq04_ha_recommended_courses) :-
    user:query(sq04, Text),
    user:run_query(sq04, Text, outcome('SQ04', "recommended(ha,C)", BindingsStr, 'PROVABLE', 'proof_sq04.txt')),
    assertion(BindingsStr == "C=[do_an_ai, hoc_sau, tri_tue_nhan_tao]").

test(sq05_dung_candidate_courses_includes_p23) :-
    user:query(sq05, Text),
    user:run_query(sq05, Text, outcome('SQ05', "candidate(dung,C)", BindingsStr, 'PROVABLE', 'proof_sq05.txt')),
    assertion(BindingsStr == "C=[hoc_sau, khai_pha_du_lieu, tri_tue_nhan_tao]").

% ------------------------------------------------------------------------------
% NHOM 3: KIEM THU BIEN, LOI VA CHONG HARD-CODE
% ------------------------------------------------------------------------------

test(error_undeclared_predicate_not_treated_as_not_provable) :-
    user:run_query(t_undef, 'foo(an)', outcome('T_UNDEF', "foo(an)", '-', 'ERROR', '-')).

test(error_syntax_error_returns_error) :-
    user:run_query(t_syn, 'eligible(an,', outcome('T_SYN', "eligible(an,", '-', 'ERROR', '-')).

test(error_cycle_detection_with_cyclic_edges, [throws(cycle_detected)]) :-
    CyclicEdges = [a-b, b-c, c-a],
    user:check_acyclic(CyclicEdges).

test(anti_hardcode_dynamic_student_setup_cleanup, [
    setup((
        user:run_query(t_hc_before, 'eligible(em,cau_truc_du_lieu)', BeforeOut),
        assertion(BeforeOut == outcome('T_HC_BEFORE', "eligible(em,cau_truc_du_lieu)", '-', 'NOT_PROVABLE', '-')),
        user:assertz(student(em)),
        user:assertz(passed(em, lap_trinh)),
        user:assertz(passed(em, toan_roi_rac))
    )),
    cleanup((
        user:retractall(passed(em, _)),
        user:retractall(student(em))
    ))
]) :-
    user:run_query(t_hc_after, 'eligible(em,cau_truc_du_lieu)', AfterOut),
    assertion(AfterOut == outcome('T_HC_AFTER', "eligible(em,cau_truc_du_lieu)", '-', 'PROVABLE', 'proof_t_hc_after.txt')).

test(kb_integrity_65_facts_match_fact_id_both_ways) :-
    findall(Id-Fact, user:fact_id(Id, Fact), Pairs),
    length(Pairs, Count),
    assertion(Count =:= 65),
    % 1. Moi fact_id(Id, F) deu co fact that F ton tai trong module user
    forall(member(_-F, Pairs), assertion(user:clause(F, true))),
    % 2. Moi fact that trong 9 predicate du kien deu co mat trong fact_id/2
    DataPreds = [student(_), course(_), passed(_, _), requires(_, _),
                 offered(_), course_area(_, _), interested(_, _),
                 career_goal(_, _), foundation_elective(_)],
    forall((member(Template, DataPreds), user:clause(Template, true)),
           assertion(user:fact_id(_, Template))).

:- end_tests(course_advising_v1).