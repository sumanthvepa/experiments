import Mathlib

open EuclideanGeometry

theorem pythagoras {V P : Type*} [NormedAddCommGroup V] [InnerProductSpace ℝ V]
    [MetricSpace P] [NormedAddTorsor V P]
    (A B C : P) (h : ∠ A C B = Real.pi / 2) :
    dist A B * dist A B = dist A C * dist A C + dist B C * dist B C :=
  (dist_sq_eq_dist_sq_add_dist_sq_iff_angle_eq_pi_div_two A C B).mpr h
