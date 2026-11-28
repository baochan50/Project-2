% ==============================================================================
% File: src/rules.pl
% Mo ta: Tap luat suy dien (Horn rules) cho bai toan tu van dang ky hoc phan
%        (Phien ban V1 - Tri tue nhan tao).
% Rang buoc: Chi chua Horn clause thuan; tuyet doi khong dung \+, forall,
%            findall hay cau truc dieu khien (->).
% ==============================================================================

:- discontiguous prerequisite/2,
                 eligible/2,
                 candidate/2.

% Marker gan nhan ma luat (Pxx) cho proof engine ma khong lam thay doi logic
rid(_).

% ------------------------------------------------------------------------------
% NHOM 1: QUAN HE TIEN QUYET (P01 - P02)
% ------------------------------------------------------------------------------

% P01: Neu P la tien quyet truc tiep cua C thi P la tien quyet cua C.
prerequisite(P, C) :-
    rid(p01),
    requires(C, P).

% P02: Neu M la tien quyet truc tiep cua C va P la tien quyet cua M thi P la tien quyet cua C.
% Luu y: Dat requires(C, M) truoc prerequisite(P, M) de tranh de quy trai.
prerequisite(P, C) :-
    rid(p02),
    requires(C, M),
    prerequisite(P, M).

% ------------------------------------------------------------------------------
% NHOM 2: DIEU KIEN DANG KY HOC PHAN (P10 - P15)
% Moi hoc phan co mot rule eligible/2 rieng biet.
% ------------------------------------------------------------------------------

% P10: Sinh vien du dieu kien hoc Cau truc du lieu neu da hoan thanh Lap trinh,
%      Toan roi rac va hoc phan duoc mo.
eligible(S, cau_truc_du_lieu) :-
    rid(p10),
    student(S),
    passed(S, lap_trinh),
    passed(S, toan_roi_rac),
    offered(cau_truc_du_lieu).

% P11: Sinh vien du dieu kien hoc Xac suat neu da hoan thanh Lap trinh,
%      Toan roi rac va hoc phan duoc mo.
eligible(S, xac_suat) :-
    rid(p11),
    student(S),
    passed(S, lap_trinh),
    passed(S, toan_roi_rac),
    offered(xac_suat).

% P12: Sinh vien du dieu kien hoc Tri tue nhan tao neu da hoan thanh Cau truc du lieu,
%      Xac suat va hoc phan duoc mo.
eligible(S, tri_tue_nhan_tao) :-
    rid(p12),
    student(S),
    passed(S, cau_truc_du_lieu),
    passed(S, xac_suat),
    offered(tri_tue_nhan_tao).

% P13: Sinh vien du dieu kien hoc Khai pha du lieu neu da hoan thanh Cau truc du lieu
%      va hoc phan duoc mo.
eligible(S, khai_pha_du_lieu) :-
    rid(p13),
    student(S),
    passed(S, cau_truc_du_lieu),
    offered(khai_pha_du_lieu).

% P14: Sinh vien du dieu kien hoc Hoc sau neu da hoan thanh Tri tue nhan tao,
%      Toan roi rac va hoc phan duoc mo.
eligible(S, hoc_sau) :-
    rid(p14),
    student(S),
    passed(S, tri_tue_nhan_tao),
    passed(S, toan_roi_rac),
    offered(hoc_sau).

% P15: Sinh vien du dieu kien hoc Do an AI neu da hoan thanh Tri tue nhan tao,
%      Khai pha du lieu va hoc phan duoc mo.
eligible(S, do_an_ai) :-
    rid(p15),
    student(S),
    passed(S, tri_tue_nhan_tao),
    passed(S, khai_pha_du_lieu),
    offered(do_an_ai).

% ------------------------------------------------------------------------------
% NHOM 3: DE XUAT VA UNG VIEN HOC PHAN (P20 - P23)
% ------------------------------------------------------------------------------

% P20: Mot hoc phan duoc de xuat neu sinh vien du dieu kien va quan tam den
%      linh vuc cua hoc phan do.
recommended(S, C) :-
    rid(p20),
    course(C),
    eligible(S, C),
    course_area(C, A),
    interested(S, A).

% P21: Mot de xuat co muc uu tien neu dong thoi phu hop voi muc tieu nghe nghiep
%      cua sinh vien.
priority_recommend(S, C) :-
    rid(p21),
    recommended(S, C),
    course_area(C, A),
    career_goal(S, A).

% P22: Mot hoc phan la ung vien neu hoc phan do duoc de xuat.
% Luu y: P22 phai dung truoc P23 de Q05 thu P22 truoc, that bai roi moi qua P23.
candidate(S, C) :-
    rid(p22),
    recommended(S, C).

% P23: Mot hoc phan cung la ung vien neu sinh vien du dieu kien va hoc phan la
%      tu chon nen tang.
candidate(S, C) :-
    rid(p23),
    eligible(S, C),
    foundation_elective(C).