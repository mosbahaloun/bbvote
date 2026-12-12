// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "./ElectionConfig.sol";

interface IPoseidon2 { function poseidon(uint256[2] calldata) external pure returns (uint256); }
interface IPoseidon4 { function poseidon(uint256[4] calldata) external pure returns (uint256); }
interface IPoseidon5 { function poseidon(uint256[5] calldata) external pure returns (uint256); }
interface IPoseidon6 { function poseidon(uint256[6] calldata) external pure returns (uint256); }

interface IVoteVerifier {
    function verifyProof(uint[2] calldata, uint[2][2] calldata, uint[2] calldata, uint[N_VOTE] calldata) external view returns (bool);
}
interface IRegisterVerifier {
    function verifyProof(uint[2] calldata, uint[2][2] calldata, uint[2] calldata, uint[N_REG] calldata) external view returns (bool);
}
interface IPartialVerifier {
    function verifyProof(uint[2] calldata, uint[2][2] calldata, uint[2] calldata, uint[N_PART] calldata) external view returns (bool);
}
interface ICancelVerifier {
    function verifyProof(uint[2] calldata, uint[2][2] calldata, uint[2] calldata, uint[N_CANCEL] calldata) external view returns (bool);
}
interface IVoteBatchVerifier {
    function verifyBatch(uint256[8][] calldata proofs, uint256[N_VOTE][] calldata pubs) external view returns (bool);
}
interface ICombineVerifier {
    function verifyProof(uint[2] calldata, uint[2][2] calldata, uint[2] calldata, uint[N_COMB] calldata) external view returns (bool);
}

/// @title Batch-size-1 election contract (core protocol)
/// @notice Phases: key approval -> registration (EA, proven appends) -> freeze ->
///         voting (anyone relays; tags per epoch; ciphertexts bound to the proof)
///         -> aggregate (tallier, transcript-audited) -> partial decryptions
///         (proven) -> result (proven).
contract Election {
    struct Proof { uint[2] a; uint[2][2] b; uint[2] c; }
    struct BallotIn { uint256 tau; uint256 epoch; uint256[4] enf; uint256[4 * C] ballot; Proof pf; }

    struct Setup {
        address ea;
        address[N_TRUSTEES] trustees;
        address voteVerifier;
        address registerVerifier;
        address partialVerifier;
        address combineVerifier;
        address cancelVerifier;
        address voteBatchVerifier;
        address p2;
        address p4;
        address p5;
        address p6;
        uint64 regEnd;
        uint64 voteStart;
        uint64 voteEnd;
        uint64 epochLen;
        uint256 eid;
        uint256 Kep;
        uint256 weighted;
        uint256[6] mode; // vmin, vmax, unique, squared, smin, smax
    }

    // Baby Jubjub subgroup order
    uint256 constant L = 2736030358979909402780800718157159386076813972158567259200215660948447373041;

    Setup public cfg;
    mapping(address => uint256) public trusteeIndex; // 1-based

    // keys
    bool public keysSet;
    uint256[2] public YE;
    uint256[2] public YC;
    uint256[2] public Z;
    uint256[2][N_TRUSTEES] public hE; // verification keys of election-key shares
    bytes32 public keyBundleHash; // hash of the full DKG output (incl. YC and Z share keys)
    uint256 public paramsHash;
    mapping(bytes32 => uint256) public approvals;
    mapping(bytes32 => mapping(uint256 => bool)) public approvedBy;

    // registration
    uint256 public root;
    uint256 public escRoot; // tree of H(escrow) leaves, same positions as the voter tree
    uint256 public frozenEscRoot;
    uint256 public nextSubIndex;
    uint256 public registeredLeaves;
    bool public frozen;
    uint256 public frozenRoot;

    // voting
    mapping(uint256 => bool) public usedTag;
    uint256 public ballotCount;
    bytes32 public ballotChain;

    // cancellations (in-person votes, recovered credentials)
    uint256 public cancelCount;

    // tally
    bool public aggregatePosted;
    uint256[4 * C] public aggregate; // per field: alpha.x, alpha.y, beta.x, beta.y
    uint256 public countedBallots;
    bytes32 public filterTranscriptHash;
    mapping(uint256 => uint256[2 * C]) private partials;
    mapping(uint256 => bool) public hasPartial;
    bool public finalized;
    uint256[C] public result;

    event KeysApproved(address indexed trustee, bytes32 digest, uint256 count);
    event KeysSet(uint256 paramsHash);
    event BatchRegistered(uint256 indexed subIndex, uint256[B] leaves, uint256 newRoot, bytes escrowData);
    event RegistrationFrozen(uint256 root, uint256 leaves);
    event BallotCast(uint256 indexed index, uint256 tau, uint256 epoch, uint256[4] enf, uint256[4 * C] ballot);
    event Cancellation(uint256 indexed index, uint256[4] entry);
    event AggregatePosted(uint256[4 * C] aggregate, uint256 countedBallots, bytes32 transcriptHash);
    event PartialDecryption(uint256 indexed trustee, uint256[2 * C] D);
    event ResultFinalized(uint8[T] quorum, uint256[C] result);

    modifier onlyEA() { require(msg.sender == cfg.ea, "only EA"); _; }
    modifier onlyTrustee() { require(trusteeIndex[msg.sender] != 0, "only trustee"); _; }

    constructor(Setup memory s) {
        cfg = s;
        for (uint256 i = 0; i < N_TRUSTEES; i++) {
            require(s.trustees[i] != address(0) && trusteeIndex[s.trustees[i]] == 0, "bad trustee");
            trusteeIndex[s.trustees[i]] = i + 1;
        }
        require(s.regEnd <= s.voteStart && s.voteStart < s.voteEnd && s.epochLen > 0, "bad times");
        // empty-tree root, computed on-chain so nobody can start from a forged root
        uint256 z = 0;
        for (uint256 i = 0; i < DEPTH; i++) z = IPoseidon2(s.p2).poseidon([z, z]);
        root = z;
        escRoot = z;
    }

    // ------------------------------------------------------------------ keys
    /// @notice Each trustee approves the DKG output; at T matching approvals it becomes final.
    function approveKeys(
        uint256[2] calldata _YE,
        uint256[2] calldata _YC,
        uint256[2] calldata _Z,
        uint256[2][N_TRUSTEES] calldata _hE,
        bytes32 _bundle
    ) external onlyTrustee {
        require(!keysSet, "keys set");
        bytes32 d = keccak256(abi.encode(_YE, _YC, _Z, _hE, _bundle));
        uint256 me = trusteeIndex[msg.sender];
        require(!approvedBy[d][me], "already approved");
        approvedBy[d][me] = true;
        approvals[d] += 1;
        emit KeysApproved(msg.sender, d, approvals[d]);
        if (approvals[d] >= T) {
            YE = _YE;
            YC = _YC;
            Z = _Z;
            hE = _hE;
            keyBundleHash = _bundle;
            uint256 keyH = IPoseidon4(cfg.p4).poseidon([_YE[0], _YE[1], _YC[0], _YC[1]]);
            uint256 modeH = IPoseidon6(cfg.p6).poseidon(cfg.mode);
            paramsHash = IPoseidon5(cfg.p5).poseidon([cfg.eid, keyH, modeH, cfg.Kep, cfg.weighted]);
            keysSet = true;
            emit KeysSet(paramsHash);
        }
    }

    // ---------------------------------------------------------- registration
    /// @notice EA appends B voter leaves and the B matching escrow leaves H(escrow), each
    ///         with a proof of correct append. Escrows, idc, weights and escrow proofs
    ///         travel in escrowData; auditors check escLeaves[i] = H(escrow_i).
    function registerBatch(
        uint256[B] calldata leaves,
        uint256 newRoot,
        Proof calldata pf,
        uint256[B] calldata escLeaves,
        uint256 newEscRoot,
        Proof calldata escPf,
        bytes calldata escrowData
    ) external onlyEA {
        require(keysSet, "keys not set");
        require(!frozen && block.timestamp < cfg.regEnd, "registration closed");
        uint256[N_REG] memory pub;
        pub[0] = root;
        pub[1] = newRoot;
        pub[2] = nextSubIndex;
        uint256 n;
        for (uint256 i = 0; i < B; i++) {
            pub[3 + i] = leaves[i];
            if (leaves[i] != 0) n++;
        }
        require(IRegisterVerifier(cfg.registerVerifier).verifyProof(pf.a, pf.b, pf.c, pub), "bad append proof");
        pub[0] = escRoot;
        pub[1] = newEscRoot;
        for (uint256 i = 0; i < B; i++) {
            require((escLeaves[i] == 0) == (leaves[i] == 0), "escrow leaf mismatch");
            pub[3 + i] = escLeaves[i];
        }
        require(IRegisterVerifier(cfg.registerVerifier).verifyProof(escPf.a, escPf.b, escPf.c, pub), "bad escrow append proof");
        emit BatchRegistered(nextSubIndex, leaves, newRoot, escrowData);
        root = newRoot;
        escRoot = newEscRoot;
        nextSubIndex += 1;
        registeredLeaves += n;
    }

    function freeze() external {
        require(!frozen && block.timestamp >= cfg.regEnd, "cannot freeze yet");
        frozen = true;
        frozenRoot = root;
        frozenEscRoot = escRoot;
        emit RegistrationFrozen(root, registeredLeaves);
    }

    // ---------------------------------------------------------------- voting
    function currentEpoch() public view returns (uint256) {
        require(block.timestamp >= cfg.voteStart, "voting not open");
        return (block.timestamp - cfg.voteStart) / cfg.epochLen;
    }

    function _pub(uint256 tau, uint256 epoch, uint256[4] calldata enf, uint256[4 * C] calldata ballot)
        internal
        view
        returns (uint256[N_VOTE] memory pub)
    {
        pub[0] = paramsHash;
        pub[1] = frozenRoot;
        pub[2] = tau;
        pub[3] = epoch;
        for (uint256 i = 0; i < 4; i++) pub[4 + i] = enf[i];
        for (uint256 i = 0; i < 4 * C; i++) pub[8 + i] = ballot[i];
    }

    function _open() internal view {
        require(frozen, "registration not frozen");
        require(block.timestamp >= cfg.voteStart && block.timestamp < cfg.voteEnd, "voting closed");
    }

    function _claimTag(uint256 tau, uint256 epoch) internal {
        require(epoch == currentEpoch(), "stale epoch");
        require(!usedTag[tau], "tag used");
        usedTag[tau] = true;
    }

    function _record(uint256 tau, uint256 epoch, uint256[4] calldata enf, uint256[4 * C] calldata ballot) internal {
        ballotChain = keccak256(abi.encode(ballotChain, tau, epoch, enf, ballot));
        emit BallotCast(ballotCount, tau, epoch, enf, ballot);
        ballotCount += 1;
    }

    /// @notice Anyone may submit (the voter or any relayer). The ciphertexts are
    ///         public inputs of the proof, so they cannot be altered in transit.
    function castVote(
        uint256 tau,
        uint256 epoch,
        uint256[4] calldata enf,
        uint256[4 * C] calldata ballot,
        Proof calldata pf
    ) external {
        _open();
        _claimTag(tau, epoch);
        require(IVoteVerifier(cfg.voteVerifier).verifyProof(pf.a, pf.b, pf.c, _pub(tau, epoch, enf, ballot)), "bad ballot proof");
        _record(tau, epoch, enf, ballot);
    }

    /// @notice A relayer submits several ballots in one transaction; all proofs are
    ///         checked together with one batched pairing check. If any proof is
    ///         invalid, the whole batch is rejected.
    function castVoteBatch(BallotIn[] calldata bs) external {
        _open();
        uint256 n = bs.length;
        require(n > 0 && n <= 128, "batch size");
        uint256[8][] memory proofs = new uint256[8][](n);
        uint256[N_VOTE][] memory pubs = new uint256[N_VOTE][](n);
        for (uint256 i = 0; i < n; i++) {
            BallotIn calldata b = bs[i];
            _claimTag(b.tau, b.epoch);
            pubs[i] = _pub(b.tau, b.epoch, b.enf, b.ballot);
            proofs[i] = [b.pf.a[0], b.pf.a[1], b.pf.b[0][0], b.pf.b[0][1], b.pf.b[1][0], b.pf.b[1][1], b.pf.c[0], b.pf.c[1]];
        }
        require(IVoteBatchVerifier(cfg.voteBatchVerifier).verifyBatch(proofs, pubs), "bad batch proof");
        for (uint256 i = 0; i < n; i++) _record(bs[i].tau, bs[i].epoch, bs[i].enf, bs[i].ballot);
    }

    // -------------------------------------------------------------- cancellation
    /// @notice EA posts one entry per in-person voter or recovered credential: a
    ///         re-randomised escrow with a proof that it comes from SOME registered
    ///         escrow, without revealing which. Allowed until the aggregate is posted.
    function submitCancellation(uint256[4] calldata entry, Proof calldata pf) external onlyEA {
        require(frozen && !aggregatePosted, "not accepting cancellations");
        uint256[N_CANCEL] memory pub;
        pub[0] = paramsHash;
        pub[1] = frozenEscRoot;
        for (uint256 i = 0; i < 4; i++) pub[2 + i] = entry[i];
        require(ICancelVerifier(cfg.cancelVerifier).verifyProof(pf.a, pf.b, pf.c, pub), "bad cancellation proof");
        emit Cancellation(cancelCount, entry);
        cancelCount += 1;
    }

    // ----------------------------------------------------------------- tally
    /// @notice Version 1: the EA acts as tallier and posts the aggregate of the
    ///         filtered ballots with the hash of the public filter transcript;
    ///         anyone re-checks it with the auditor script. (In the full design
    ///         this step is proven by the zkVM tally proof.)
    function postAggregate(uint256[4 * C] calldata A, uint256 counted, bytes32 transcriptHash) external onlyEA {
        require(block.timestamp >= cfg.voteEnd, "voting not over");
        require(!aggregatePosted, "already posted");
        aggregate = A;
        countedBallots = counted;
        filterTranscriptHash = transcriptHash;
        aggregatePosted = true;
        emit AggregatePosted(A, counted, transcriptHash);
    }

    function submitPartial(uint256[2 * C] calldata D, Proof calldata pf) external onlyTrustee {
        require(aggregatePosted && !finalized, "not in tally");
        uint256 k = trusteeIndex[msg.sender];
        require(!hasPartial[k], "already submitted");
        uint256[N_PART] memory pub;
        pub[0] = hE[k - 1][0];
        pub[1] = hE[k - 1][1];
        for (uint256 j = 0; j < C; j++) {
            pub[2 + 2 * j] = aggregate[4 * j];
            pub[3 + 2 * j] = aggregate[4 * j + 1];
        }
        for (uint256 i = 0; i < 2 * C; i++) pub[2 + 2 * C + i] = D[i];
        require(IPartialVerifier(cfg.partialVerifier).verifyProof(pf.a, pf.b, pf.c, pub), "bad partial proof");
        partials[k] = D;
        hasPartial[k] = true;
        emit PartialDecryption(k, D);
    }

    function getPartial(uint256 k) external view returns (uint256[2 * C] memory) {
        return partials[k];
    }

    /// @notice Anyone combines T verified partial decryptions into the result.
    function finalize(uint8[T] calldata Q, uint256[C] calldata M, Proof calldata pf) external {
        require(aggregatePosted && !finalized, "not in tally");
        for (uint256 i = 0; i < T; i++) {
            require(Q[i] >= 1 && Q[i] <= N_TRUSTEES && hasPartial[Q[i]], "bad quorum");
            for (uint256 j = 0; j < i; j++) require(Q[i] != Q[j], "duplicate");
        }
        uint256[N_COMB] memory pub;
        uint256 o = 0;
        for (uint256 j = 0; j < C; j++) {
            pub[o++] = aggregate[4 * j + 2];
            pub[o++] = aggregate[4 * j + 3];
        }
        for (uint256 i = 0; i < T; i++) {
            uint256[2 * C] storage D = partials[Q[i]];
            for (uint256 x = 0; x < 2 * C; x++) pub[o++] = D[x];
        }
        for (uint256 i = 0; i < T; i++) pub[o++] = _lagrange(Q, i);
        for (uint256 j = 0; j < C; j++) pub[o++] = M[j];
        require(ICombineVerifier(cfg.combineVerifier).verifyProof(pf.a, pf.b, pf.c, pub), "bad combine proof");
        result = M;
        finalized = true;
        emit ResultFinalized(Q, M);
    }

    function getResult() external view returns (uint256[C] memory) {
        return result;
    }

    // lambda_i = prod_{j != i} Q_j / (Q_j - Q_i)  (mod L)
    function _lagrange(uint8[T] calldata Q, uint256 i) internal view returns (uint256) {
        uint256 num = 1;
        uint256 den = 1;
        for (uint256 j = 0; j < T; j++) {
            if (j == i) continue;
            num = mulmod(num, Q[j], L);
            den = mulmod(den, addmod(Q[j], L - uint256(Q[i]), L), L);
        }
        return mulmod(num, _expmod(den, L - 2), L);
    }

    function _expmod(uint256 b, uint256 e) internal view returns (uint256 r) {
        bytes memory input = abi.encode(uint256(32), uint256(32), uint256(32), b, e, L);
        (bool ok, bytes memory out) = address(0x05).staticcall(input);
        require(ok, "expmod");
        r = abi.decode(out, (uint256));
    }
}
