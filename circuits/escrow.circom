pragma circom 2.1.6;

include "./lib.circom";

/*
  Registration escrow proof (Phase 1).

  Public:  paramsHash, idc, esc[4]
  Proves:  idc = H(sk) and esc = Enc_YC(H(sk, eid) * G; r)

  The EA checks this proof before inserting the voter's leaf, and it is
  published with the registration batch so anyone can re-check it. The escrow
  is later used only inside the private cancellation filter; trustees never
  learn sk or the nullifier.
*/
template Escrow() {
    signal input paramsHash;
    signal input idc;
    signal input esc[4];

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

    signal input sk;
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

    component h = Poseidon(1);
    h.inputs[0] <== sk;
    h.out === idc;

    component nf = Poseidon(2);
    nf.inputs[0] <== sk;
    nf.inputs[1] <== eid;
    component nfG = NullifierPoint();
    nfG.nf <== nf.out;

    component enc = ElGamalEnc();
    enc.M[0] <== nfG.out[0];
    enc.M[1] <== nfG.out[1];
    enc.r <== r;
    enc.Y[0] <== YC[0];
    enc.Y[1] <== YC[1];
    esc[0] === enc.c1[0];
    esc[1] === enc.c1[1];
    esc[2] === enc.c2[0];
    esc[3] === enc.c2[1];
}

component main {public [paramsHash, idc, esc]} = Escrow();
