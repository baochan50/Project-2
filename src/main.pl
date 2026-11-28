% ==============================================================================
% File: src/main.pl
% Mo ta: Diem vao chinh cua he thong tu van dang ky hoc phan (V1).
%        - Nap explanation.pl TRUOC rules.pl de term_expansion bat ten bien.
%        - Parse va chay tong quat moi query (ground & co bien) khong re nhanh Qxx.
%        - Doi chieu noi bo giua SWI-Prolog call/1 va Meta-interpreter prove/4.
%        - Bat loi cu phap, existence_error, cycle, loop/depth -> ERROR.
%        - Xuat results/query_results.txt, results/proof_*.txt, results/errors.log.
% ==============================================================================

:- use_module(library(filesex)).
:- use_module(library(lists)).

% 1. Nap explanation.pl TRUOC rules.pl de term_expansion ghi nhan ten bien that
:- [knowledge_base, explanation, rules].

% ------------------------------------------------------------------------------
% 2. DANH SACH QUERY DUOI DANG DU LIEU TEXT (Q01 - Q10 & SQ01 - SQ05)
% ------------------------------------------------------------------------------

query(q01, 'eligible(an,tri_tue_nhan_tao)').
query(q02, 'recommended(an,tri_tue_nhan_tao)').
query(q03, 'priority_recommend(an,tri_tue_nhan_tao)').
query(q04, 'prerequisite(lap_trinh,do_an_ai)').
query(q05, 'candidate(binh,khai_pha_du_lieu)').
query(q06, 'eligible(chi,cau_truc_du_lieu)').
query(q07, 'recommended(binh,khai_pha_du_lieu)').
query(q08, 'prerequisite(do_an_ai,lap_trinh)').
query(q09, 'eligible(dung,Course)').
query(q10, 'prerequisite(P,do_an_ai)').

query(sq01, 'eligible(ha,hoc_sau)').
query(sq02, 'priority_recommend(ha,hoc_sau)').
query(sq03, 'eligible(an,do_an_ai)').
query(sq04, 'recommended(ha,C)').
query(sq05, 'candidate(dung,C)').

% ------------------------------------------------------------------------------
% 3. DIEM VAO CHINH (main/0) VA CHAY QUERY TUY Y (run_text/1)
% ------------------------------------------------------------------------------

main :-
    make_directory_path('results'),
    clear_error_log,
    catch(
        check_kb_acyclic,
        cycle_detected,
        (
            log_error('SYSTEM', 'GRAPH_CYCLE', 'ERROR_CYCLE: Phat hien chu trinh trong do thi requires/2.'),
            writeln('ERROR_CYCLE'),
            halt(1)
        )
    ),
    findall(Id-Text, query(Id, Text), Queries),
    open('results/query_results.txt', write, ResStream, [encoding(utf8)]),
    call_cleanup(
        run_all_queries(Queries, ResStream),
        close(ResStream)
    ).

run_all_queries([], _).
run_all_queries([Id-Text|Rest], ResStream) :-
    run_query(Id, Text, Outcome),
    write_result_row(ResStream, Outcome),
    run_all_queries(Rest, ResStream).

% Chay mot query an tu dong lenh:
% swipl -q -s src/main.pl -g "run_text('eligible(ha,hoc_sau)')" -t halt
run_text(Text) :-
    make_directory_path('results'),
    catch(
        check_kb_acyclic,
        cycle_detected,
        (
            writeln('ERROR_CYCLE'),
            halt(1)
        )
    ),
    % Tao ID duy nhat theo thoi gian thuc de khong ghi de file proof giua cac lan chay
    get_time(Now),
    Stamp is round(Now * 1000),
    format(atom(CustomId), 'custom_~w', [Stamp]),
    run_query(CustomId, Text, outcome(IdStr, CleanQuery, BindingsStr, Result, ProofFile)),
    format('~w | ~w | ~w | ~w | ~w~n', [IdStr, CleanQuery, BindingsStr, Result, ProofFile]),
    (   ProofFile \== '-'
  ->  format(atom(FullProofPath), 'results/~w', [ProofFile]),
      (   exists_file(FullProofPath)
      ->  read_file_to_string(FullProofPath, Content, [encoding(utf8)]),
          writeln('--- PROOF ---'),
          write(Content)
      ;   true
      )
  ;   true
  ).

% ------------------------------------------------------------------------------
% 4. HAM CHUNG run_query/3 (XU LY TONG QUAT, KHONG RE NHANH THEO MA Qxx)
% ------------------------------------------------------------------------------

run_query(Id, Text, Outcome) :-
    run_query_(Id, Text, Result),
    Outcome = Result.

run_query_(Id, Text, Outcome) :-
    upcase_atom(Id, UpperId),
    normalize_query_text(Text, CleanQueryStr),
    catch(
        parse_query_term(Text, Goal, VarNames),
        ParseErr,
        (
            format_error_reason(ParseErr, Reason),
            log_error(UpperId, Text, Reason),
            Outcome = outcome(UpperId, CleanQueryStr, '-', 'ERROR', '-')
        )
    ),
    (   var(Outcome)
    ->  catch(
            validate_goal_defined(Goal),
            DefErr,
            (
                format_error_reason(DefErr, Reason),
                log_error(UpperId, Text, Reason),
                Outcome = outcome(UpperId, CleanQueryStr, '-', 'ERROR', '-')
            )
        )
    ;   true
    ),
    (   var(Outcome)
    ->  catch(
            evaluate_and_prove(Id, UpperId, CleanQueryStr, Goal, VarNames, Outcome),
            ExecErr,
            (
                format_error_reason(ExecErr, Reason),
                log_error(UpperId, Text, Reason),
                Outcome = outcome(UpperId, CleanQueryStr, '-', 'ERROR', '-')
            )
        )
    ;   true
    ).

parse_query_term(Text, Goal, VarNames) :-
    (   atom(Text) -> Atom = Text ; atom_string(Atom, Text) ),
    read_term_from_atom(Atom, Goal, [variable_names(VarNames)]),
    (   var(Goal)
    ->  throw(error(instantiation_error, context(parse_query_term/3, 'Query khong duoc la bien tu do')))
    ;   true
    ).

validate_goal_defined(Goal) :-
    (   \+ callable(Goal)
    ->  throw(error(type_error(callable, Goal), _))
    ;   true
    ),
    functor(Goal, F, A),
    (   \+ predicate_property(Goal, defined)
    ->  throw(error(existence_error(procedure, F/A), _))
    ;   true
    ).

% ------------------------------------------------------------------------------
% 5. THUC THI VA DOI CHIEU NOI BO (GROUND VS VARIABLE QUERY)
% ------------------------------------------------------------------------------

evaluate_and_prove(Id, UpperId, CleanQueryStr, Goal, [], Outcome) :- !,
    (   call(Goal)
    ->  NativeResult = provable
    ;   NativeResult = not_provable
    ),
    (   prove_query(Goal, Proof)
    ->  MetaResult = provable
    ;   MetaResult = not_provable
    ),
    (   NativeResult \== MetaResult
    ->  format(string(MismatchMsg), 'Internal mismatch: call/1=~w nhung prove/4=~w', [NativeResult, MetaResult]),
        throw(internal_mismatch(MismatchMsg))
    ;   true
    ),
    (   NativeResult == provable
    ->  build_proof_filename(Id, RelPath, FileNameOnly),
        write_single_proof_file(RelPath, Proof),
        Outcome = outcome(UpperId, CleanQueryStr, '-', 'PROVABLE', FileNameOnly)
    ;   Outcome = outcome(UpperId, CleanQueryStr, '-', 'NOT_PROVABLE', '-')
    ).

evaluate_and_prove(Id, UpperId, CleanQueryStr, Goal, VarNames, Outcome) :-
    VarNames \= [],
    extract_var_list(VarNames, VarsTemplate),
    (   setof(VarsTemplate, Goal, NativeSols)
    ->  NativeResult = provable
    ;   NativeResult = not_provable,
        NativeSols = []
    ),
    (   NativeResult == provable
    ->  prove_each_binding(NativeSols, VarsTemplate, Goal, VarNames, BindingProofPairs),
        format_bindings_summary(VarNames, NativeSols, BindingsStr),
        build_proof_filename(Id, RelPath, FileNameOnly),
        write_multi_proof_file(RelPath, BindingProofPairs),
        Outcome = outcome(UpperId, CleanQueryStr, BindingsStr, 'PROVABLE', FileNameOnly)
    ;   (   once(prove_query(Goal, _))
        ->  throw(internal_mismatch('Internal mismatch: setof/3 that bai nhung prove/4 thanh cong'))
        ;   Outcome = outcome(UpperId, CleanQueryStr, '-', 'NOT_PROVABLE', '-')
        )
    ).

extract_var_list([], []).
extract_var_list([_Name=Var|Rest], [Var|VRest]) :-
    extract_var_list(Rest, VRest).

prove_each_binding([], _, _, _, []).
prove_each_binding([SolVals|Rest], VarsTemplate, Goal, VarNames, [Label-Proof|PRest]) :-
    copy_term(VarsTemplate-Goal, SolVals-BoundGoal),
    format_single_binding_label(VarNames, SolVals, Label),
    (   once(prove_query(BoundGoal, Proof))
    ->  true
    ;   format(string(Msg), 'Internal mismatch: binding ~w dung voi call/1 nhung prove/4 that bai', [Label]),
        throw(internal_mismatch(Msg))
    ),
    prove_each_binding(Rest, VarsTemplate, Goal, VarNames, PRest).

% ------------------------------------------------------------------------------
% 6. DINH DANG BINDINGS & GHI FILE KET QUA / PROOF / ERROR LOG
% ------------------------------------------------------------------------------

format_bindings_summary([VarName=_], Sols, BindingsStr) :- !,
    maplist(single_val_to_clean_str, Sols, ValStrs),
    atomic_list_concat(ValStrs, ', ', JoinedVals),
    format(string(BindingsStr), '~w=[~w]', [VarName, JoinedVals]).
format_bindings_summary(VarNames, Sols, BindingsStr) :-
    maplist(format_tuple_binding(VarNames), Sols, TupleStrs),
    atomic_list_concat(TupleStrs, ', ', JoinedTuples),
    format(string(BindingsStr), '[~w]', [JoinedTuples]).

single_val_to_clean_str([Val], Str) :-
    term_to_clean_string(Val, Str).

format_tuple_binding(VarNames, SolVals, TupleStr) :-
    format_single_binding_label(VarNames, SolVals, Inner),
    format(string(TupleStr), '(~w)', [Inner]).

format_single_binding_label(VarNames, SolVals, Label) :-
    pair_names_vals(VarNames, SolVals, PairStrs),
    atomic_list_concat(PairStrs, ', ', Label).

pair_names_vals([], [], []).
pair_names_vals([Name=_|NRest], [Val|VRest], [PairStr|PRest]) :-
    term_to_clean_string(Val, ValStr),
    format(string(PairStr), '~w=~w', [Name, ValStr]),
    pair_names_vals(NRest, VRest, PRest).

write_result_row(Stream, outcome(UpperId, CleanQueryStr, BindingsStr, Result, ProofFile)) :-
    write(Stream, UpperId),
    write(Stream, ' | '),
    write(Stream, CleanQueryStr),
    write(Stream, ' | '),
    write(Stream, BindingsStr),
    write(Stream, ' | '),
    write(Stream, Result),
    write(Stream, ' | '),
    write(Stream, ProofFile),
    nl(Stream).

build_proof_filename(Id, RelPath, FileNameOnly) :-
    downcase_atom(Id, LowerId),
    format(atom(FileNameOnly), 'proof_~w.txt', [LowerId]),
    format(atom(RelPath), 'results/~w', [FileNameOnly]).

write_single_proof_file(FilePath, Proof) :-
    open(FilePath, write, Out, [encoding(utf8)]),
    call_cleanup(
        write_proof(Out, Proof),
        close(Out)
    ).

write_multi_proof_file(FilePath, BindingProofPairs) :-
    open(FilePath, write, Out, [encoding(utf8)]),
    call_cleanup(
        write_multi_proof_loop(Out, BindingProofPairs),
        close(Out)
    ).

write_multi_proof_loop(_, []).
write_multi_proof_loop(Out, [Label-Proof|Rest]) :-
    format(Out, '--- binding ~w ---~n', [Label]),
    write_proof(Out, Proof),
    (   Rest \== []
    ->  nl(Out)
    ;   true
    ),
    write_multi_proof_loop(Out, Rest).

normalize_query_text(Text, CleanStr) :-
    (   atom(Text) -> atom_string(Text, S) ; S = Text ),
    split_string(S, "", " \t\r\n", [Trimmed]),
    string_chars(Trimmed, Chars),
    remove_spaces_outside_quotes(Chars, false, CleanChars),
    string_chars(CleanStr, CleanChars).

remove_spaces_outside_quotes([], _, []).
remove_spaces_outside_quotes(['\''|Rest], InQuote, ['\''|Out]) :- !,
    ( InQuote == true -> NextQ = false ; NextQ = true ),
    remove_spaces_outside_quotes(Rest, NextQ, Out).
remove_spaces_outside_quotes([' '|Rest], false, Out) :- !,
    remove_spaces_outside_quotes(Rest, false, Out).
remove_spaces_outside_quotes([C|Rest], InQuote, [C|Out]) :-
    remove_spaces_outside_quotes(Rest, InQuote, Out).

% ------------------------------------------------------------------------------
% 7. GHI NHAN LOI (results/errors.log)
% ------------------------------------------------------------------------------

clear_error_log :-
    open('results/errors.log', write, Out, [encoding(utf8)]),
    close(Out).

log_error(QueryId, QueryText, Reason) :-
    open('results/errors.log', append, Out, [encoding(utf8)]),
    call_cleanup(
        format(Out, '[~w] Query: ~w | Error: ~w~n', [QueryId, QueryText, Reason]),
        close(Out)
    ).

format_error_reason(error(syntax_error(Msg), _), Reason) :- !,
    format(string(Reason), 'syntax_error: ~w', [Msg]).
format_error_reason(error(existence_error(Type, Obj), _), Reason) :- !,
    format(string(Reason), 'existence_error(~w, ~w)', [Type, Obj]).
format_error_reason(depth_limit_exceeded, 'depth_limit_exceeded (> 100)') :- !.
format_error_reason(loop_detected, 'loop_detected (ancestor variant =@=)') :- !.
format_error_reason(cycle_detected, 'ERROR_CYCLE: cycle in requires/2') :- !.
format_error_reason(internal_mismatch(Msg), Msg) :- !.
format_error_reason(Other, Reason) :-
    format(string(Reason), '~w', [Other]).