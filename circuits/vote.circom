pragma circom 2.1.6;

include "./lib.circom";

/*
  Ballot proof (Phase 2).

  Public inputs
    paramsHash   hash of all election parameters (keys, ballot rules, eid, ...)
    root         eligibility tree root the voter proves membership against
    tau          per-ballot tag  = H(sk, eid, epoch, k), k < Kep
    epoch        voting epoch the ballot belongs to
    enf[4]       Enc_YC(nf * G), nf = H(sk, eid)   (the nullifier is never public)
    ballot[C][4] Enc_YE(v_j * G) for each ballot field j

  The circuit proves:
    1. the parameters hash to paramsHash
    2. H(H(sk), w) is a leaf under root
    3. tau is well formed and k < Kep
    4. enf encrypts H(sk, eid) * G under YC
    5. every ballot ciphertext encrypts v_j * G under YE
    6. v lies in the choice space:
         vmin <= v_j <= vmax,
         all v_j distinct if uniq = 1,
         smin <= sum_j v_j^(1+sq) <= smaxEff, smaxEff = weighted ? w : smax
*/
template Vote(DEPTH, C, VBITS, SBITS, KBITS) {
    // ---- public
    signal input paramsHash;
    signal input root;
    signal input tau;
    signal input epoch;
    signal input enf[4];
    signal input ballot[C][4];

    // ---- private election parameters (bound by paramsHash)
    signal input eid;
    signal input Kep;
    signal input weighted;
    signal input YE[2];
    signal input YC[2];
    signal input vmin;
    signal input vmax;
    signal input uniq;
    signal input sq;
    signal input smin;
    signal input smax;

    // ---- private voter witness
    signal input sk;
    signal input w;
    signal input pathElements[DEPTH];
    signal input pathIndices[DEPTH];
    signal input k;
    signal input v[C];
    signal input r[C];
    signal input rnf;

    // 1. parameters
    component ph = ParamsHash();
    ph.eid <== eid;
    ph.Kep <== Kep;
    ph.weighted <== weighted;
    ph.YE[0] <== YE[0];
    ph.YE[1] <== YE[1];
    ph.YC[0] <== YC[0];
    ph.YC[1] <== YC[1];
    ph.vmin <== vmin;
    ph.vmax <== vmax;
    ph.uniq <== uniq;
    ph.sq <== sq;
    ph.smin <== smin;
    ph.smax <== smax;
    ph.out === paramsHash;

    weighted * (weighted - 1) === 0;
    uniq * (uniq - 1) === 0;
    sq * (sq - 1) === 0;

    // 2. membership
    component idc = Poseidon(1);
    idc.inputs[0] <== sk;
    component wBits = Num2Bits(32);
    wBits.in <== w;
    component leaf = Poseidon(2);
    leaf.inputs[0] <== idc.out;
    leaf.inputs[1] <== w;

    component mr = MerkleRoot(DEPTH);
    mr.leaf <== leaf.out;
    for (var i = 0; i < DEPTH; i++) {
        mr.pathElements[i] <== pathElements[i];
        mr.pathIndices[i] <== pathIndices[i];
    }
    mr.root === root;

    // 3. tag
    component kBits = Num2Bits(KBITS);
    kBits.in <== k;
    component kepBits = Num2Bits(KBITS);
    kepBits.in <== Kep;
    component kLt = LessThan(KBITS);
    kLt.in[0] <== k;
    kLt.in[1] <== Kep;
    kLt.out === 1;

    component tauH = Poseidon(4);
    tauH.inputs[0] <== sk;
    tauH.inputs[1] <== eid;
    tauH.inputs[2] <== epoch;
    tauH.inputs[3] <== k;
    tauH.out === tau;

    // 4. encrypted nullifier
    component nf = Poseidon(2);
    nf.inputs[0] <== sk;
    nf.inputs[1] <== eid;
    component nfG = NullifierPoint();
    nfG.nf <== nf.out;
    component encNf = ElGamalEnc();
    encNf.M[0] <== nfG.out[0];
    encNf.M[1] <== nfG.out[1];
    encNf.r <== rnf;
    encNf.Y[0] <== YC[0];
    encNf.Y[1] <== YC[1];
    enf[0] === encNf.c1[0];
    enf[1] === encNf.c1[1];
    enf[2] === encNf.c2[0];
    enf[3] === encNf.c2[1];

    // 5. ballot encryption + 6. choice space
    component vminBits = Num2Bits(VBITS);
    vminBits.in <== vmin;
    component vmaxBits = Num2Bits(VBITS);
    vmaxBits.in <== vmax;

    component vBits[C];
    component vG[C];
    component enc[C];
    component geMin[C];
    component leMax[C];
    signal vsq[C];
    signal extra[C];
    var S = 0;
    for (var j = 0; j < C; j++) {
        vBits[j] = Num2Bits(VBITS);
        vBits[j].in <== v[j];

        vG[j] = SmallMulBase(VBITS);
        for (var b = 0; b < VBITS; b++) vG[j].bits[b] <== vBits[j].out[b];

        enc[j] = ElGamalEnc();
        enc[j].M[0] <== vG[j].out[0];
        enc[j].M[1] <== vG[j].out[1];
        enc[j].r <== r[j];
        enc[j].Y[0] <== YE[0];
        enc[j].Y[1] <== YE[1];
        ballot[j][0] === enc[j].c1[0];
        ballot[j][1] === enc[j].c1[1];
        ballot[j][2] === enc[j].c2[0];
        ballot[j][3] === enc[j].c2[1];

        geMin[j] = LessEqThan(VBITS);
        geMin[j].in[0] <== vmin;
        geMin[j].in[1] <== v[j];
        geMin[j].out === 1;

        leMax[j] = LessEqThan(VBITS);
        leMax[j].in[0] <== v[j];
        leMax[j].in[1] <== vmax;
        leMax[j].out === 1;

        vsq[j] <== v[j] * v[j];
        extra[j] <== sq * (vsq[j] - v[j]);
        S += v[j] + extra[j];
    }

    // all-different (ranking)
    component eq[C][C];
    for (var i = 0; i < C; i++) {
        for (var j = i + 1; j < C; j++) {
            eq[i][j] = IsEqual();
            eq[i][j].in[0] <== v[i];
            eq[i][j].in[1] <== v[j];
            uniq * eq[i][j].out === 0;
        }
    }

    // budget
    signal total;
    total <== S;
    signal smaxEff;
    smaxEff <== smax + weighted * (w - smax);

    component totBits = Num2Bits(SBITS);
    totBits.in <== total;
    component sminBits = Num2Bits(SBITS);
    sminBits.in <== smin;
    component smaxBits = Num2Bits(SBITS);
    smaxBits.in <== smaxEff;

    component geS = LessEqThan(SBITS);
    geS.in[0] <== smin;
    geS.in[1] <== total;
    geS.out === 1;
    component leS = LessEqThan(SBITS);
    leS.in[0] <== total;
    leS.in[1] <== smaxEff;
    leS.out === 1;
}
