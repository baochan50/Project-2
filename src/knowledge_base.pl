% ==============================================================================
% File: src/knowledge_base.pl
% Mo ta: Co so tri thuc (Knowledge Base) cho bai toan tu van dang ky hoc phan
%        (Phien ban V1 - Tri tue nhan tao).
% Rang buoc: Chi chua Horn clause thuan (facts), khong chua negation hay cau
%            truc dieu khien.
% ==============================================================================

:- dynamic student/1,
           course/1,
           passed/2,
           requires/2,
           offered/1,
           course_area/2,
           interested/2,
           career_goal/2,
           foundation_elective/1.

% ------------------------------------------------------------------------------
% PHAN 1: 65 SU KIEN CO SO (F01 - F65)
% ------------------------------------------------------------------------------

% --- Sinh vien (F01 - F05) ---
student(an).                                    % F01
student(binh).                                  % F02
student(chi).                                   % F03
student(dung).                                  % F04
student(ha).                                    % F05

% --- Hoc phan (F06 - F13) ---
course(lap_trinh).                              % F06
course(toan_roi_rac).                           % F07
course(cau_truc_du_lieu).                       % F08
course(xac_suat).                               % F09
course(tri_tue_nhan_tao).                       % F10
course(khai_pha_du_lieu).                       % F11
course(hoc_sau).                                % F12
course(do_an_ai).                               % F13

% --- Lich su hoc tap cua An (F14 - F18) ---
passed(an, lap_trinh).                          % F14
passed(an, toan_roi_rac).                       % F15
passed(an, cau_truc_du_lieu).                   % F16
passed(an, xac_suat).                           % F17
passed(an, khai_pha_du_lieu).                   % F18

% --- Lich su hoc tap cua Binh (F19 - F21) ---
passed(binh, lap_trinh).                        % F19
passed(binh, toan_roi_rac).                     % F20
passed(binh, cau_truc_du_lieu).                 % F21

% --- Lich su hoc tap cua Chi (F22) ---
passed(chi, lap_trinh).                         % F22

% --- Lich su hoc tap cua Dung (F23 - F27) ---
passed(dung, lap_trinh).                        % F23
passed(dung, toan_roi_rac).                     % F24
passed(dung, cau_truc_du_lieu).                 % F25
passed(dung, xac_suat).                         % F26
passed(dung, tri_tue_nhan_tao).                 % F27

% --- Lich su hoc tap cua Ha (F28 - F33) ---
passed(ha, lap_trinh).                          % F28
passed(ha, toan_roi_rac).                       % F29
passed(ha, cau_truc_du_lieu).                   % F30
passed(ha, xac_suat).                           % F31
passed(ha, tri_tue_nhan_tao).                   % F32
passed(ha, khai_pha_du_lieu).                   % F33

% --- Dieu kien tien quyet truc tiep: requires(Course, Prereq) (F34 - F44) ---
requires(cau_truc_du_lieu, lap_trinh).          % F34
requires(cau_truc_du_lieu, toan_roi_rac).       % F35
requires(xac_suat, lap_trinh).                  % F36
requires(xac_suat, toan_roi_rac).               % F37
requires(tri_tue_nhan_tao, cau_truc_du_lieu).   % F38
requires(tri_tue_nhan_tao, xac_suat).           % F39
requires(khai_pha_du_lieu, cau_truc_du_lieu).   % F40
requires(hoc_sau, tri_tue_nhan_tao).            % F41
requires(hoc_sau, toan_roi_rac).                % F42
requires(do_an_ai, tri_tue_nhan_tao).           % F43
requires(do_an_ai, khai_pha_du_lieu).           % F44

% --- Hoc phan mo trong hoc ky (F45 - F50) ---
offered(cau_truc_du_lieu).                      % F45
offered(xac_suat).                              % F46
offered(tri_tue_nhan_tao).                      % F47
offered(khai_pha_du_lieu).                      % F48
offered(hoc_sau).                               % F49
offered(do_an_ai).                              % F50

% --- Linh vuc cua hoc phan: course_area(Course, Area) (F51 - F56) ---
course_area(cau_truc_du_lieu, nen_tang).        % F51
course_area(xac_suat, nen_tang).                % F52
course_area(tri_tue_nhan_tao, ai).              % F53
course_area(khai_pha_du_lieu, data).            % F54
course_area(hoc_sau, ai).                       % F55
course_area(do_an_ai, ai).                      % F56

% --- Linh vuc quan tam cua sinh vien: interested(Student, Area) (F57 - F61) ---
interested(an, ai).                             % F57
interested(binh, ai).                           % F58
interested(chi, data).                          % F59
interested(dung, ai).                           % F60
interested(ha, ai).                             % F61

% --- Muc tieu nghe nghiep: career_goal(Student, Area) (F62 - F64) ---
career_goal(an, ai).                            % F62
career_goal(dung, ai).                          % F63
career_goal(ha, ai).                            % F64

% --- Hoc phan tu chon nen tang (F65) ---
foundation_elective(khai_pha_du_lieu).          % F65


% ------------------------------------------------------------------------------
% PHAN 2: BANG ANH XA MA FACT (fact_id/2) PHUC VU PROOF ENGINE
% ------------------------------------------------------------------------------

fact_id(f01, student(an)).
fact_id(f02, student(binh)).
fact_id(f03, student(chi)).
fact_id(f04, student(dung)).
fact_id(f05, student(ha)).

fact_id(f06, course(lap_trinh)).
fact_id(f07, course(toan_roi_rac)).
fact_id(f08, course(cau_truc_du_lieu)).
fact_id(f09, course(xac_suat)).
fact_id(f10, course(tri_tue_nhan_tao)).
fact_id(f11, course(khai_pha_du_lieu)).
fact_id(f12, course(hoc_sau)).
fact_id(f13, course(do_an_ai)).

fact_id(f14, passed(an, lap_trinh)).
fact_id(f15, passed(an, toan_roi_rac)).
fact_id(f16, passed(an, cau_truc_du_lieu)).
fact_id(f17, passed(an, xac_suat)).
fact_id(f18, passed(an, khai_pha_du_lieu)).

fact_id(f19, passed(binh, lap_trinh)).
fact_id(f20, passed(binh, toan_roi_rac)).
fact_id(f21, passed(binh, cau_truc_du_lieu)).

fact_id(f22, passed(chi, lap_trinh)).

fact_id(f23, passed(dung, lap_trinh)).
fact_id(f24, passed(dung, toan_roi_rac)).
fact_id(f25, passed(dung, cau_truc_du_lieu)).
fact_id(f26, passed(dung, xac_suat)).
fact_id(f27, passed(dung, tri_tue_nhan_tao)).

fact_id(f28, passed(ha, lap_trinh)).
fact_id(f29, passed(ha, toan_roi_rac)).
fact_id(f30, passed(ha, cau_truc_du_lieu)).
fact_id(f31, passed(ha, xac_suat)).
fact_id(f32, passed(ha, tri_tue_nhan_tao)).
fact_id(f33, passed(ha, khai_pha_du_lieu)).

fact_id(f34, requires(cau_truc_du_lieu, lap_trinh)).
fact_id(f35, requires(cau_truc_du_lieu, toan_roi_rac)).
fact_id(f36, requires(xac_suat, lap_trinh)).
fact_id(f37, requires(xac_suat, toan_roi_rac)).
fact_id(f38, requires(tri_tue_nhan_tao, cau_truc_du_lieu)).
fact_id(f39, requires(tri_tue_nhan_tao, xac_suat)).
fact_id(f40, requires(khai_pha_du_lieu, cau_truc_du_lieu)).
fact_id(f41, requires(hoc_sau, tri_tue_nhan_tao)).
fact_id(f42, requires(hoc_sau, toan_roi_rac)).
fact_id(f43, requires(do_an_ai, tri_tue_nhan_tao)).
fact_id(f44, requires(do_an_ai, khai_pha_du_lieu)).

fact_id(f45, offered(cau_truc_du_lieu)).
fact_id(f46, offered(xac_suat)).
fact_id(f47, offered(tri_tue_nhan_tao)).
fact_id(f48, offered(khai_pha_du_lieu)).
fact_id(f49, offered(hoc_sau)).
fact_id(f50, offered(do_an_ai)).

fact_id(f51, course_area(cau_truc_du_lieu, nen_tang)).
fact_id(f52, course_area(xac_suat, nen_tang)).
fact_id(f53, course_area(tri_tue_nhan_tao, ai)).
fact_id(f54, course_area(khai_pha_du_lieu, data)).
fact_id(f55, course_area(hoc_sau, ai)).
fact_id(f56, course_area(do_an_ai, ai)).

fact_id(f57, interested(an, ai)).
fact_id(f58, interested(binh, ai)).
fact_id(f59, interested(chi, data)).
fact_id(f60, interested(dung, ai)).
fact_id(f61, interested(ha, ai)).

fact_id(f62, career_goal(an, ai)).
fact_id(f63, career_goal(dung, ai)).
fact_id(f64, career_goal(ha, ai)).

fact_id(f65, foundation_elective(khai_pha_du_lieu)).