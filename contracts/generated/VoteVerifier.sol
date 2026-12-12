// SPDX-License-Identifier: GPL-3.0
/*
    Copyright 2021 0KIMS association.

    This file is generated with [snarkJS](https://github.com/iden3/snarkjs).

    snarkJS is a free software: you can redistribute it and/or modify it
    under the terms of the GNU General Public License as published by
    the Free Software Foundation, either version 3 of the License, or
    (at your option) any later version.

    snarkJS is distributed in the hope that it will be useful, but WITHOUT
    ANY WARRANTY; without even the implied warranty of MERCHANTABILITY
    or FITNESS FOR A PARTICULAR PURPOSE. See the GNU General Public
    License for more details.

    You should have received a copy of the GNU General Public License
    along with snarkJS. If not, see <https://www.gnu.org/licenses/>.
*/

pragma solidity >=0.7.0 <0.9.0;

contract VoteVerifier {
    // Scalar field size
    uint256 constant r    = 21888242871839275222246405745257275088548364400416034343698204186575808495617;
    // Base field size
    uint256 constant q   = 21888242871839275222246405745257275088696311157297823662689037894645226208583;

    // Verification Key data
    uint256 constant alphax  = 2619956698644407768943660736222940100839453438573077830491415634038082289265;
    uint256 constant alphay  = 425453200020217744214399995312986509891175042654320204758610300863229638238;
    uint256 constant betax1  = 20827622452489548906563862750046213495220525988881327363448895190402519854833;
    uint256 constant betax2  = 12755459670364406442188054777634665342240257995465123309195619364603655431989;
    uint256 constant betay1  = 12386284533267455626427624844154367969100478491743755933059531920702622707924;
    uint256 constant betay2  = 12665526482769905618880630561350915387163091505211959236484452833122564084063;
    uint256 constant gammax1 = 11559732032986387107991004021392285783925812861821192530917403151452391805634;
    uint256 constant gammax2 = 10857046999023057135944570762232829481370756359578518086990519993285655852781;
    uint256 constant gammay1 = 4082367875863433681332203403145435568316851327593401208105741076214120093531;
    uint256 constant gammay2 = 8495653923123431417604973247489272438418190587263600148770280649306958101930;
    uint256 constant deltax1 = 13174232381834751739487589690301439123593642420437605151063742692586976209240;
    uint256 constant deltax2 = 3303978158197234750109022814036056505278245567629920422898992054271435324101;
    uint256 constant deltay1 = 16822483660201218245944549848620424308492324686974965725550842776885202567535;
    uint256 constant deltay2 = 8222580023934388728000890483396267080949428454214456638469901568282547638903;

    
    uint256 constant IC0x = 19085948550340774502649374748452184744264288833835698428671689856955944316900;
    uint256 constant IC0y = 11889707692096313904949390870730155909371780151403681701652361080460601144836;
    
    uint256 constant IC1x = 10084029472080221302045751457054906984598625614578342969159692222489182165057;
    uint256 constant IC1y = 19506540387183448156417293576332143793710262421268178261075746801608908391726;
    
    uint256 constant IC2x = 15705533706394508026362827630575351109990776459469996632209559873485011241315;
    uint256 constant IC2y = 3207212265363492007747418104158827848131210224874904039811257884021008763618;
    
    uint256 constant IC3x = 21343686362297677410506595309039167056834574532749731597229893838561634098033;
    uint256 constant IC3y = 8871383813030354732094420209854950235345732021958639194271415108812442799919;
    
    uint256 constant IC4x = 1484296210644364861247302712793606047200858802014685927977742494091895131712;
    uint256 constant IC4y = 14874655459608448779440097555325972938630078997837100030052000458904603439182;
    
    uint256 constant IC5x = 574159739301451541908142815835611632761128991781822727224227869723652528942;
    uint256 constant IC5y = 15265715492027958357154176085287716863789324885374298486016076687998861350420;
    
    uint256 constant IC6x = 16532855139455389740334507709613804716837489465699881718325272580361435400757;
    uint256 constant IC6y = 11906574686150431251356632092028687598067514509925750200978680154649571932288;
    
    uint256 constant IC7x = 17856674819296429509134352351557952855231427632527871176873334058527464562651;
    uint256 constant IC7y = 3352265817641720702754579667845490649784371796777530207107510740221424167944;
    
    uint256 constant IC8x = 17588916314201113075664264848068050684236658918095692184810694963687020999499;
    uint256 constant IC8y = 7507614032565915028402905920383147657728936780082334070869105206031260172550;
    
    uint256 constant IC9x = 13092354436691588168652861742507075429821429342357441203736591400492882875206;
    uint256 constant IC9y = 8837795508721325840344026763361756365251254709637984917615196165964500210352;
    
    uint256 constant IC10x = 12330968328728603151448882001481160372253117177946509424518367277649095172017;
    uint256 constant IC10y = 15403639457864824007129884265243536548357692100291552998478625178601038521822;
    
    uint256 constant IC11x = 11681787249638673826990565736544638578765227127163891308557435658768858321559;
    uint256 constant IC11y = 4044267806038663117291286012168963524976884979338037469924068070581184124050;
    
    uint256 constant IC12x = 16730976891275678360057461182796184721291760068796762923419489360929903613801;
    uint256 constant IC12y = 2503365289322182221687410810812685208829859840806358513628627540615984526120;
    
    uint256 constant IC13x = 20058799383563525708980831670514172829273494391442918332755181480152036901183;
    uint256 constant IC13y = 16950945964721880845953076345949823821721794161823920722758596286558599232403;
    
    uint256 constant IC14x = 16089544839114264297504149056391446504163300717289564493181388067851951271074;
    uint256 constant IC14y = 21054909530733982035097210509822077951247599724377663478456543699444657877285;
    
    uint256 constant IC15x = 6283036966001155195064921552263883403495146014065152304392934837534173395178;
    uint256 constant IC15y = 20017310703352363548932815642555663867852403891834693509967395538538493061443;
    
    uint256 constant IC16x = 5652915457843114482180122538617966007592933846181599977464911913422171690771;
    uint256 constant IC16y = 18787818789535210066717170993557640406907328137898781738202337707348716717287;
    
    uint256 constant IC17x = 14540477646364887792034029771232284027938595324711524517915971247282272910462;
    uint256 constant IC17y = 21598240593781433383766176957986373169202794465226320443653542801641102361690;
    
    uint256 constant IC18x = 2393949833008030819913888298464746376145381538965494201853700278760641165924;
    uint256 constant IC18y = 7155321226264661293374123132758134139952537371693404562342379838594590109881;
    
    uint256 constant IC19x = 17439131701966571178103009410629753774908981633657291729707516054834085711977;
    uint256 constant IC19y = 3809293012869240650749789216541514385429186204294625189203789156516461000580;
    
    uint256 constant IC20x = 5160406974879688945913944880739757787582350182837975832608061053110898261617;
    uint256 constant IC20y = 13345261593556487931511677607107107842427304252190252855908693150866470666011;
    
    uint256 constant IC21x = 13473299536072163619108308366383048474066846694203993822293782680465979792768;
    uint256 constant IC21y = 15981150988226967481772133331319972945806199176447603981589690257920336289584;
    
    uint256 constant IC22x = 17041363591605119695375210436413922864296711475283612622904597584943069055413;
    uint256 constant IC22y = 19231217134137929062471881628462387511617030054420729775279332025487837408485;
    
    uint256 constant IC23x = 3887552689841334901852034378197372310852767955730367920611255912909049963610;
    uint256 constant IC23y = 3894552790944903127237526246153941833964223841409036082741447446379024079619;
    
    uint256 constant IC24x = 7624345089509444033077783859739325714284568322515441522214419132724395439224;
    uint256 constant IC24y = 17031371505806635987688160782318924699350781951816148432753211538142697053125;
    
    uint256 constant IC25x = 8197135832334974425615391752652285119057678104212854395084739510516079968210;
    uint256 constant IC25y = 7031121329389918563885343152725035253995611591417372833466245159467255973460;
    
    uint256 constant IC26x = 2194387787718725497421345284687756125671322671175568042171631160488246601526;
    uint256 constant IC26y = 3539756512039755604714582566250024319371239698741758952098477249602913312581;
    
    uint256 constant IC27x = 20979943580528173017748447386128935199933916280632639441011829742616997054234;
    uint256 constant IC27y = 10304200158906449715167599652990363604563432673689990083520822686018757969774;
    
    uint256 constant IC28x = 19966536853455071253268156523168656568052781921024394073451512967453879032912;
    uint256 constant IC28y = 1048126144444868934458638796352262936022556692621637161508860019999922988774;
    
 
    // Memory data
    uint16 constant pVk = 0;
    uint16 constant pPairing = 128;

    uint16 constant pLastMem = 896;

    function verifyProof(uint[2] calldata _pA, uint[2][2] calldata _pB, uint[2] calldata _pC, uint[28] calldata _pubSignals) public view returns (bool) {
        assembly {
            function checkField(v) {
                if iszero(lt(v, r)) {
                    mstore(0, 0)
                    return(0, 0x20)
                }
            }
            
            // G1 function to multiply a G1 value(x,y) to value in an address
            function g1_mulAccC(pR, x, y, s) {
                let success
                let mIn := mload(0x40)
                mstore(mIn, x)
                mstore(add(mIn, 32), y)
                mstore(add(mIn, 64), s)

                success := staticcall(sub(gas(), 2000), 7, mIn, 96, mIn, 64)

                if iszero(success) {
                    mstore(0, 0)
                    return(0, 0x20)
                }

                mstore(add(mIn, 64), mload(pR))
                mstore(add(mIn, 96), mload(add(pR, 32)))

                success := staticcall(sub(gas(), 2000), 6, mIn, 128, pR, 64)

                if iszero(success) {
                    mstore(0, 0)
                    return(0, 0x20)
                }
            }

            function checkPairing(pA, pB, pC, pubSignals, pMem) -> isOk {
                let _pPairing := add(pMem, pPairing)
                let _pVk := add(pMem, pVk)

                mstore(_pVk, IC0x)
                mstore(add(_pVk, 32), IC0y)

                // Compute the linear combination vk_x
                
                g1_mulAccC(_pVk, IC1x, IC1y, calldataload(add(pubSignals, 0)))
                
                g1_mulAccC(_pVk, IC2x, IC2y, calldataload(add(pubSignals, 32)))
                
                g1_mulAccC(_pVk, IC3x, IC3y, calldataload(add(pubSignals, 64)))
                
                g1_mulAccC(_pVk, IC4x, IC4y, calldataload(add(pubSignals, 96)))
                
                g1_mulAccC(_pVk, IC5x, IC5y, calldataload(add(pubSignals, 128)))
                
                g1_mulAccC(_pVk, IC6x, IC6y, calldataload(add(pubSignals, 160)))
                
                g1_mulAccC(_pVk, IC7x, IC7y, calldataload(add(pubSignals, 192)))
                
                g1_mulAccC(_pVk, IC8x, IC8y, calldataload(add(pubSignals, 224)))
                
                g1_mulAccC(_pVk, IC9x, IC9y, calldataload(add(pubSignals, 256)))
                
                g1_mulAccC(_pVk, IC10x, IC10y, calldataload(add(pubSignals, 288)))
                
                g1_mulAccC(_pVk, IC11x, IC11y, calldataload(add(pubSignals, 320)))
                
                g1_mulAccC(_pVk, IC12x, IC12y, calldataload(add(pubSignals, 352)))
                
                g1_mulAccC(_pVk, IC13x, IC13y, calldataload(add(pubSignals, 384)))
                
                g1_mulAccC(_pVk, IC14x, IC14y, calldataload(add(pubSignals, 416)))
                
                g1_mulAccC(_pVk, IC15x, IC15y, calldataload(add(pubSignals, 448)))
                
                g1_mulAccC(_pVk, IC16x, IC16y, calldataload(add(pubSignals, 480)))
                
                g1_mulAccC(_pVk, IC17x, IC17y, calldataload(add(pubSignals, 512)))
                
                g1_mulAccC(_pVk, IC18x, IC18y, calldataload(add(pubSignals, 544)))
                
                g1_mulAccC(_pVk, IC19x, IC19y, calldataload(add(pubSignals, 576)))
                
                g1_mulAccC(_pVk, IC20x, IC20y, calldataload(add(pubSignals, 608)))
                
                g1_mulAccC(_pVk, IC21x, IC21y, calldataload(add(pubSignals, 640)))
                
                g1_mulAccC(_pVk, IC22x, IC22y, calldataload(add(pubSignals, 672)))
                
                g1_mulAccC(_pVk, IC23x, IC23y, calldataload(add(pubSignals, 704)))
                
                g1_mulAccC(_pVk, IC24x, IC24y, calldataload(add(pubSignals, 736)))
                
                g1_mulAccC(_pVk, IC25x, IC25y, calldataload(add(pubSignals, 768)))
                
                g1_mulAccC(_pVk, IC26x, IC26y, calldataload(add(pubSignals, 800)))
                
                g1_mulAccC(_pVk, IC27x, IC27y, calldataload(add(pubSignals, 832)))
                
                g1_mulAccC(_pVk, IC28x, IC28y, calldataload(add(pubSignals, 864)))
                

                // -A
                mstore(_pPairing, calldataload(pA))
                mstore(add(_pPairing, 32), mod(sub(q, calldataload(add(pA, 32))), q))

                // B
                mstore(add(_pPairing, 64), calldataload(pB))
                mstore(add(_pPairing, 96), calldataload(add(pB, 32)))
                mstore(add(_pPairing, 128), calldataload(add(pB, 64)))
                mstore(add(_pPairing, 160), calldataload(add(pB, 96)))

                // alpha1
                mstore(add(_pPairing, 192), alphax)
                mstore(add(_pPairing, 224), alphay)

                // beta2
                mstore(add(_pPairing, 256), betax1)
                mstore(add(_pPairing, 288), betax2)
                mstore(add(_pPairing, 320), betay1)
                mstore(add(_pPairing, 352), betay2)

                // vk_x
                mstore(add(_pPairing, 384), mload(add(pMem, pVk)))
                mstore(add(_pPairing, 416), mload(add(pMem, add(pVk, 32))))


                // gamma2
                mstore(add(_pPairing, 448), gammax1)
                mstore(add(_pPairing, 480), gammax2)
                mstore(add(_pPairing, 512), gammay1)
                mstore(add(_pPairing, 544), gammay2)

                // C
                mstore(add(_pPairing, 576), calldataload(pC))
                mstore(add(_pPairing, 608), calldataload(add(pC, 32)))

                // delta2
                mstore(add(_pPairing, 640), deltax1)
                mstore(add(_pPairing, 672), deltax2)
                mstore(add(_pPairing, 704), deltay1)
                mstore(add(_pPairing, 736), deltay2)


                let success := staticcall(sub(gas(), 2000), 8, _pPairing, 768, _pPairing, 0x20)

                isOk := and(success, mload(_pPairing))
            }

            let pMem := mload(0x40)
            mstore(0x40, add(pMem, pLastMem))

            // Validate that all evaluations ∈ F
            
            checkField(calldataload(add(_pubSignals, 0)))
            
            checkField(calldataload(add(_pubSignals, 32)))
            
            checkField(calldataload(add(_pubSignals, 64)))
            
            checkField(calldataload(add(_pubSignals, 96)))
            
            checkField(calldataload(add(_pubSignals, 128)))
            
            checkField(calldataload(add(_pubSignals, 160)))
            
            checkField(calldataload(add(_pubSignals, 192)))
            
            checkField(calldataload(add(_pubSignals, 224)))
            
            checkField(calldataload(add(_pubSignals, 256)))
            
            checkField(calldataload(add(_pubSignals, 288)))
            
            checkField(calldataload(add(_pubSignals, 320)))
            
            checkField(calldataload(add(_pubSignals, 352)))
            
            checkField(calldataload(add(_pubSignals, 384)))
            
            checkField(calldataload(add(_pubSignals, 416)))
            
            checkField(calldataload(add(_pubSignals, 448)))
            
            checkField(calldataload(add(_pubSignals, 480)))
            
            checkField(calldataload(add(_pubSignals, 512)))
            
            checkField(calldataload(add(_pubSignals, 544)))
            
            checkField(calldataload(add(_pubSignals, 576)))
            
            checkField(calldataload(add(_pubSignals, 608)))
            
            checkField(calldataload(add(_pubSignals, 640)))
            
            checkField(calldataload(add(_pubSignals, 672)))
            
            checkField(calldataload(add(_pubSignals, 704)))
            
            checkField(calldataload(add(_pubSignals, 736)))
            
            checkField(calldataload(add(_pubSignals, 768)))
            
            checkField(calldataload(add(_pubSignals, 800)))
            
            checkField(calldataload(add(_pubSignals, 832)))
            
            checkField(calldataload(add(_pubSignals, 864)))
            

            // Validate all evaluations
            let isValid := checkPairing(_pA, _pB, _pC, _pubSignals, pMem)

            mstore(0, isValid)
             return(0, 0x20)
         }
     }
 }
