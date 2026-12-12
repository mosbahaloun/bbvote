pragma circom 2.1.6;

include "../node_modules/circomlib/circuits/poseidon.circom";
include "../node_modules/circomlib/circuits/bitify.circom";
include "../node_modules/circomlib/circuits/comparators.circom";
include "../node_modules/circomlib/circuits/babyjub.circom";
include "../node_modules/circomlib/circuits/escalarmulfix.circom";
include "../node_modules/circomlib/circuits/escalarmulany.circom";

// Generator of the prime-order subgroup of Baby Jubjub (circomlib "Base8").
function BASE8() {
    return [
        5299619240641551281634865583518297030282874472190772894086521144482721001553,
        16950150798460657717958625567821834550301663161624707787222815936182638968203
    ];
}

// Nullifier base H: a second generator of the prime-order subgroup with
// unknown discrete log relative to BASE8 (nothing up my sleeve). It is
// lib/crypto.js pedersenH(): try-and-increment on Poseidon(0x50454452 "PEDR",
// ctr) decoded as a packed point (ctr = 0 succeeds), times the cofactor 8;
// checked L*H = identity and H != identity.
function NULLIFIER_BASE() {
    return [
        18145466697110931438991568774489992605939804972939006847452254873154109881504,
        6711909130755065496356243141987865037313346180860710307466831922715880401704
    ];
}

// Compile-time Baby Jubjub point addition (twisted Edwards, a = 168700, d = 168696).
function babyAddConst(x1, y1, x2, y2) {
    var a = 168700;
    var d = 168696;
    var t = d * x1 * x2 * y1 * y2;
    var x3 = (x1 * y2 + y1 * x2) / (1 + t);
    var y3 = (y1 * y2 - a * x1 * x2) / (1 - t);
    return [x3, y3];
}

// out = (sum_i bits[i] * 2^i) * G for a small scalar given in bits.
// Uses complete Edwards addition from the identity, so a zero scalar is fine
// (circomlib's EscalarMulFix is not defined for a zero scalar).
template SmallMulBase(n) {
    signal input bits[n];
    signal output out[2];

    var P[n][2];
    var g[2] = BASE8();
    P[0][0] = g[0];
    P[0][1] = g[1];
    for (var i = 1; i < n; i++) {
        var dbl[2] = babyAddConst(P[i-1][0], P[i-1][1], P[i-1][0], P[i-1][1]);
        P[i][0] = dbl[0];
        P[i][1] = dbl[1];
    }

    component adders[n];
    signal accx[n + 1];
    signal accy[n + 1];
    accx[0] <== 0;
    accy[0] <== 1;
    for (var i = 0; i < n; i++) {
        bits[i] * (bits[i] - 1) === 0;
        adders[i] = BabyAdd();
        adders[i].x1 <== accx[i];
        adders[i].y1 <== accy[i];
        adders[i].x2 <== bits[i] * P[i][0];
        adders[i].y2 <== 1 + bits[i] * (P[i][1] - 1);
        accx[i + 1] <== adders[i].xout;
        accy[i + 1] <== adders[i].yout;
    }
    out[0] <== accx[n];
    out[1] <== accy[n];
}

// ElGamal on Baby Jubjub: c1 = r*G, c2 = M + r*Y. The randomness r must be
// below 2^253 and non-zero (honest provers sample it uniformly below the
// subgroup order).
template ElGamalEnc() {
    signal input M[2];
    signal input r;
    signal input Y[2];
    signal output c1[2];
    signal output c2[2];

    component rb = Num2Bits(253);
    rb.in <== r;

    component rG = EscalarMulFix(253, BASE8());
    for (var i = 0; i < 253; i++) rG.e[i] <== rb.out[i];

    component rY = EscalarMulAny(253);
    for (var i = 0; i < 253; i++) rY.e[i] <== rb.out[i];
    rY.p[0] <== Y[0];
    rY.p[1] <== Y[1];

    component add = BabyAdd();
    add.x1 <== M[0];
    add.y1 <== M[1];
    add.x2 <== rY.out[0];
    add.y2 <== rY.out[1];

    c1[0] <== rG.out[0];
    c1[1] <== rG.out[1];
    c2[0] <== add.xout;
    c2[1] <== add.yout;
}

// Root of a binary Poseidon Merkle tree from a leaf and its path.
// pathIndices[i] = 1 means the current node is the right child at level i.
template MerkleRoot(DEPTH) {
    signal input leaf;
    signal input pathElements[DEPTH];
    signal input pathIndices[DEPTH];
    signal output root;

    component h[DEPTH];
    signal cur[DEPTH + 1];
    signal left[DEPTH];
    signal right[DEPTH];
    cur[0] <== leaf;
    for (var i = 0; i < DEPTH; i++) {
        pathIndices[i] * (pathIndices[i] - 1) === 0;
        left[i] <== cur[i] + pathIndices[i] * (pathElements[i] - cur[i]);
        right[i] <== pathElements[i] + pathIndices[i] * (cur[i] - pathElements[i]);
        h[i] = Poseidon(2);
        h[i].inputs[0] <== left[i];
        h[i].inputs[1] <== right[i];
        cur[i + 1] <== h[i].out;
    }
    root <== cur[DEPTH];
}

// Election parameters hash. Keeps the many per-election constants out of the
// public inputs: the contract stores one hash, each circuit recomputes it.
//   keyHash  = H(YE.x, YE.y, YC.x, YC.y)
//   modeHash = H(vmin, vmax, unique, squared, smin, smax)
//   params   = H(eid, keyHash, modeHash, Kep, weighted)
template ParamsHash() {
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
    signal output out;

    component kh = Poseidon(4);
    kh.inputs[0] <== YE[0];
    kh.inputs[1] <== YE[1];
    kh.inputs[2] <== YC[0];
    kh.inputs[3] <== YC[1];

    component mh = Poseidon(6);
    mh.inputs[0] <== vmin;
    mh.inputs[1] <== vmax;
    mh.inputs[2] <== uniq;
    mh.inputs[3] <== sq;
    mh.inputs[4] <== smin;
    mh.inputs[5] <== smax;

    component ph = Poseidon(5);
    ph.inputs[0] <== eid;
    ph.inputs[1] <== kh.out;
    ph.inputs[2] <== mh.out;
    ph.inputs[3] <== Kep;
    ph.inputs[4] <== weighted;
    out <== ph.out;
}

// nf * H with a canonical (alias-checked) bit decomposition, so every
// credential has exactly one encoded nullifier point. H = NULLIFIER_BASE(),
// not BASE8, so the Phase 5 tag z*nf*H cannot be computed from nf and Z = z*G.
template NullifierPoint() {
    signal input nf;
    signal output out[2];
    component bits = Num2Bits_strict();
    bits.in <== nf;
    component mul = EscalarMulFix(254, NULLIFIER_BASE());
    for (var i = 0; i < 254; i++) mul.e[i] <== bits.out[i];
    out[0] <== mul.out[0];
    out[1] <== mul.out[1];
}
