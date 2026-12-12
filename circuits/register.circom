pragma circom 2.1.6;

include "./lib.circom";

/*
  Registration batch append (Phase 1).

  The EA appends exactly B = 2^LOGB leaves as one aligned subtree at position
  subIndex. The proof shows that the subtree was empty under oldRoot and that
  newRoot is oldRoot with the subtree replaced by the posted leaves. Leaves
  are public inputs, so the contract binds the proof to the posted leaves and
  nobody (including the EA) can insert anything else.
*/
template RegisterAppend(DEPTH, LOGB) {
    var B = 1 << LOGB;
    var UP = DEPTH - LOGB;

    signal input oldRoot;
    signal input newRoot;
    signal input subIndex;
    signal input leaves[B];

    signal input siblings[UP];

    // root of the new subtree
    var n = B;
    component hs[B];
    signal level[2 * B];
    for (var i = 0; i < B; i++) level[i] <== leaves[i];
    var readPos = 0;
    var writePos = B;
    var cnt = 0;
    while (n > 1) {
        for (var i = 0; i < n / 2; i++) {
            hs[cnt] = Poseidon(2);
            hs[cnt].inputs[0] <== level[readPos + 2 * i];
            hs[cnt].inputs[1] <== level[readPos + 2 * i + 1];
            level[writePos + i] <== hs[cnt].out;
            cnt++;
        }
        readPos = writePos;
        writePos = writePos + n / 2;
        n = n / 2;
    }
    signal subRoot;
    subRoot <== level[readPos];

    // root of an empty subtree of height LOGB
    component zh[LOGB];
    signal z[LOGB + 1];
    z[0] <== 0;
    for (var i = 0; i < LOGB; i++) {
        zh[i] = Poseidon(2);
        zh[i].inputs[0] <== z[i];
        zh[i].inputs[1] <== z[i];
        z[i + 1] <== zh[i].out;
    }

    component idx = Num2Bits(UP);
    idx.in <== subIndex;

    component before = MerkleRoot(UP);
    component after = MerkleRoot(UP);
    before.leaf <== z[LOGB];
    after.leaf <== subRoot;
    for (var i = 0; i < UP; i++) {
        before.pathElements[i] <== siblings[i];
        before.pathIndices[i] <== idx.out[i];
        after.pathElements[i] <== siblings[i];
        after.pathIndices[i] <== idx.out[i];
    }
    before.root === oldRoot;
    after.root === newRoot;
}

component main {public [oldRoot, newRoot, subIndex, leaves]} = RegisterAppend(20, 4);
