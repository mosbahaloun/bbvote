// Generates witnesses from the JS library for every circuit and checks them against the R1CS.
const snarkjs = require("snarkjs");
const c = require("../lib/crypto"); const pr = require("../lib/protocol");
const { MerkleTree } = require("../lib/merkle"); const { gjkr } = require("../lib/dkg");
const { stringify } = require("../lib/prover");
const C = 5, T = 3;
async function check(dir, name, input) {
  const w = `/tmp/${name}.wtns`;
  await snarkjs.wtns.calculate(stringify(input), `${dir}/${name}_js/${name}.wasm`, w);
  const ok = await snarkjs.wtns.check(`${dir}/${name}.r1cs`, w, { info(){}, warn(){}, error: console.error });
  console.log(name, ok ? "OK" : "FAILED");
}
(async () => {
  await c.init();
  const E = gjkr(5, T), Cr = gjkr(5, T);
  const p = { eid: 777n, Kep: 3n, weighted: 0n, YE: E.Y, YC: Cr.Y, vmin: 0n, vmax: 10n, uniq: 0n, sq: 0n, smin: 0n, smax: 10n };
  const tree = new MerkleTree(20);
  const voters = Array.from({ length: 16 }, () => pr.newVoter());
  // register append for the first batch
  const old = tree.root(); const sib = tree.pathAt(4, 0);
  tree.append(voters.map(v => v.leaf));
  await check("build/common", "register", { oldRoot: old, newRoot: tree.root(), subIndex: 0, leaves: voters.map(v => v.leaf), siblings: sib.pathElements });
  await check("build/common", "escrow", pr.makeEscrow(voters[0], p).input);
  const b = pr.makeBallot(voters[3], p, tree, 3, 5, 2, [3, 0, 7, 0, 0]);
  await check("build/C5", "vote", b.input);
  // partial decryption + combine on a single-ballot aggregate
  const A = pr.aggregate([b.pub.ballot], C);
  const Q = [1, 2, 4]; const lam = c.lagrangeAt0(Q);
  const D = Q.map(k => A.map(a => c.mul(a.c1, E.shares[k])));
  await check("build/C5", "partialdec", { hk: E.vk[1], alpha: A.map(a => a.c1), D: D[0], xk: E.shares[1] });
  await check("build/C5", "combine", { beta: A.map(a => a.c2), D, lambda: lam, M: [3, 0, 7, 0, 0] });
  process.exit(0);
})();
