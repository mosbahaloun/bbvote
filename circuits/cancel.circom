pragma circom 2.1.6;

include "./lib.circom";

/*
  Cancellation-list entry proof pi_L (Phase 4).

  Public:  paramsHash, escRoot (frozen escrow-tree root), out[4]
  Proves:  out is a re-randomisation, under YC, of SOME escrow whose hash is a
           leaf of the escrow tree -- without revealing which one.

  The EA posts one such entry for every voter who voted in person or
  recovered a credential. The Phase 5 filter turns each entry into the same
  blinded tag as that voter's ballots and drops them. Nobody learns whose
  credential was cancelled, and the EA cannot cancel anything that is not a
  registered escrow.
*/
template CancelEntry(DEPTH) {
    signal input paramsHash;
    signal input escRoot;
    signal input out[4];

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

    signal input esc[4];
    signal input pathElements[DEPTH];
    signal input pathIndices[DEPTH];
    signal input r;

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

    // escrow is a leaf of the escrow tree
    component leaf = Poseidon(4);
    for (var i = 0; i < 4; i++) leaf.inputs[i] <== esc[i];
    component mr = MerkleRoot(DEPTH);
    mr.leaf <== leaf.out;
    for (var i = 0; i < DEPTH; i++) {
        mr.pathElements[i] <== pathElements[i];
        mr.pathIndices[i] <== pathIndices[i];
    }
    mr.root === escRoot;

    // out = esc + Enc_YC(0; r)
    component zero = ElGamalEnc();
    zero.M[0] <== 0;
    zero.M[1] <== 1;
    zero.r <== r;
    zero.Y[0] <== YC[0];
    zero.Y[1] <== YC[1];

    component a1 = BabyAdd();
    a1.x1 <== esc[0];
    a1.y1 <== esc[1];
    a1.x2 <== zero.c1[0];
    a1.y2 <== zero.c1[1];
    component a2 = BabyAdd();
    a2.x1 <== esc[2];
    a2.y1 <== esc[3];
    a2.x2 <== zero.c2[0];
    a2.y2 <== zero.c2[1];

    out[0] === a1.xout;
    out[1] === a1.yout;
    out[2] === a2.xout;
    out[3] === a2.yout;
}

component main {public [paramsHash, escRoot, out]} = CancelEntry(20);
