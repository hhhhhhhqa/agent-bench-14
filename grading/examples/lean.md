## Question 13

### Proof record

#### Question 13.s08
```lean
induction L with
| nil => rfl
| cons X L ih =>
  simp only [List.map_cons, flipSum, List.sum_cons, edgeBit_sdiff_singleton X hv hw] at *
  exact congrArg (fun z => edgeBit X v w + z) ih
```
