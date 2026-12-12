pragma circom 2.1.6;

include "./lib.circom";

/*
  Tally combination (Phase 6).

  Public:  beta[C] (second components of the aggregate), D[T][C] (partial
           decryptions already verified on-chain), lambda[T] (Lagrange
           coefficients mod the subgroup order, computed by the contract),
           M[C] (claimed totals)
  Proves:  beta_j = M_j * G + sum_k lambda_k * D_kj  for every j.
  No secret is needed, so anyone can produce this proof.
*/
template Combine(C, T, MBITS) {
    signal input beta[C][2];
    signal input D[T][C][2];
    signal input lambda[T];
    signal input M[C];

    component lb[T];
    for (var k = 0; k < T; k++) {
        lb[k] = Num2Bits(253);
        lb[k].in <== lambda[k];
    }

    component mul[T][C];
    component acc[T][C];
    component mb[C];
    component mg[C];
    component fin[C];
    for (var j = 0; j < C; j++) {
        for (var k = 0; k < T; k++) {
            mul[k][j] = EscalarMulAny(253);
            for (var i = 0; i < 253; i++) mul[k][j].e[i] <== lb[k].out[i];
            mul[k][j].p[0] <== D[k][j][0];
            mul[k][j].p[1] <== D[k][j][1];
            acc[k][j] = BabyAdd();
            if (k == 0) {
                acc[k][j].x1 <== 0;
                acc[k][j].y1 <== 1;
            } else {
                acc[k][j].x1 <== acc[k-1][j].xout;
                acc[k][j].y1 <== acc[k-1][j].yout;
            }
            acc[k][j].x2 <== mul[k][j].out[0];
            acc[k][j].y2 <== mul[k][j].out[1];
        }
        mb[j] = Num2Bits(MBITS);
        mb[j].in <== M[j];
        mg[j] = SmallMulBase(MBITS);
        for (var i = 0; i < MBITS; i++) mg[j].bits[i] <== mb[j].out[i];

        fin[j] = BabyAdd();
        fin[j].x1 <== mg[j].out[0];
        fin[j].y1 <== mg[j].out[1];
        fin[j].x2 <== acc[T-1][j].xout;
        fin[j].y2 <== acc[T-1][j].yout;
        fin[j].xout === beta[j][0];
        fin[j].yout === beta[j][1];
    }
}
