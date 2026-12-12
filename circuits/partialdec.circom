pragma circom 2.1.6;

include "./lib.circom";

/*
  Trustee partial decryption (Phase 6).

  Public:  hk (trustee verification key), alpha[C] (first components of the
           aggregate ciphertexts), D[C] (partial decryptions)
  Proves:  hk = xk * G and D_j = xk * alpha_j for every j, for one secret
           share xk. Verified on-chain, so a trustee cannot post a wrong share.
*/
template PartialDec(C) {
    signal input hk[2];
    signal input alpha[C][2];
    signal input D[C][2];
    signal input xk;

    component b = Num2Bits(253);
    b.in <== xk;

    component h = EscalarMulFix(253, BASE8());
    for (var i = 0; i < 253; i++) h.e[i] <== b.out[i];
    h.out[0] === hk[0];
    h.out[1] === hk[1];

    component m[C];
    for (var j = 0; j < C; j++) {
        m[j] = EscalarMulAny(253);
        for (var i = 0; i < 253; i++) m[j].e[i] <== b.out[i];
        m[j].p[0] <== alpha[j][0];
        m[j].p[1] <== alpha[j][1];
        m[j].out[0] === D[j][0];
        m[j].out[1] === D[j][1];
    }
}
