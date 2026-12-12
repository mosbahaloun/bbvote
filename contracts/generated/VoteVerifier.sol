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
    uint256 constant alphax  = 14328876705685838649531992594312589641883712355120240858695724326133049264550;
    uint256 constant alphay  = 6460585887086390550751288660424233112487221883392338324859957742630921500686;
    uint256 constant betax1  = 436964600263510093210574021546835304702767019474053817511825141364295197869;
    uint256 constant betax2  = 2124967828408861451479621238091982199255925256055393866184322626396249074802;
    uint256 constant betay1  = 1942591086740675071422074240781495303599255248415208440943041788802717533164;
    uint256 constant betay2  = 17559903272338543333654803316342283611564454461585010473573504435043312360974;
    uint256 constant gammax1 = 11559732032986387107991004021392285783925812861821192530917403151452391805634;
    uint256 constant gammax2 = 10857046999023057135944570762232829481370756359578518086990519993285655852781;
    uint256 constant gammay1 = 4082367875863433681332203403145435568316851327593401208105741076214120093531;
    uint256 constant gammay2 = 8495653923123431417604973247489272438418190587263600148770280649306958101930;
    uint256 constant deltax1 = 5393240675708543301747765029989872218535610837647015156311490265200349446061;
    uint256 constant deltax2 = 3244579128015484711808674749564197480218911258994151473104214251502739762528;
    uint256 constant deltay1 = 21405569209635642321633061467699644883680968475911006337924020282901565874134;
    uint256 constant deltay2 = 5922054629317612085021669026769192584927186969205745034476152853742217848906;

    
    uint256 constant IC0x = 18178963683896939969375912698961232864930724279333032060591231743342461879096;
    uint256 constant IC0y = 11848412526291620943630605586431724746096929957332873747025549611846393817870;
    
    uint256 constant IC1x = 12419524326799256576125367401284624201337017139278488115530427436095495333177;
    uint256 constant IC1y = 8262170417022863623456021486550208406437803975032697979724107598348596260707;
    
    uint256 constant IC2x = 3257162112671193960470368911086085423684947319757462841449577239239051429907;
    uint256 constant IC2y = 8855843985918316657297342839972278900927423418857767386858758434262589998728;
    
    uint256 constant IC3x = 12856328124337196858266867986428039411429298383884597844787733875480997318118;
    uint256 constant IC3y = 4547847168727611280489520716638696325491862461524275846431142232792274973575;
    
    uint256 constant IC4x = 13393314239051975494539025868416846371991679519228727481781781095911194630113;
    uint256 constant IC4y = 15942967726628211222120451124981033070192503585002566884216070665810895689354;
    
    uint256 constant IC5x = 6271436462206092175907488975962866567061141724152342411595176225425406698111;
    uint256 constant IC5y = 7085709482575832633904420448557362809068875810882255205186475130771564742707;
    
    uint256 constant IC6x = 3926716266797440459570514851758263085796937304896045128597004153806241313375;
    uint256 constant IC6y = 4426866547036107487513897598341582367121276959725821301155940970897608068748;
    
    uint256 constant IC7x = 21042968462812990118910888444528411252236219260103487062916295349798131720219;
    uint256 constant IC7y = 15043869067568696942374592612490755324801869235318867068650083127371398067469;
    
    uint256 constant IC8x = 4314411184894186073253745342531208588853833577080248038978431628627862909685;
    uint256 constant IC8y = 16392102899748363916893934393303021326423145679385436811515604947789949589478;
    
    uint256 constant IC9x = 11248058293945096734018823899242128532399435883284250311442862070545144763055;
    uint256 constant IC9y = 7905565304415768218561411377119259282284975778251018265866781878093279012016;
    
    uint256 constant IC10x = 15428330976376083511918398619210867046406298441220179683062400473492010735912;
    uint256 constant IC10y = 3232247426294800136998145487281641962846269082880320062853332942062761523354;
    
    uint256 constant IC11x = 6150764810987257985541597068288766155107120614559739727542339894243267571751;
    uint256 constant IC11y = 21034951997136104702411644821242426221884539468527615175362319483322392032602;
    
    uint256 constant IC12x = 14307036236082668192860919310956250038571141529526361038214206234750741407885;
    uint256 constant IC12y = 11159636343915507824842387573766749434003397265579827470935466656025446127749;
    
    uint256 constant IC13x = 14927451978840133740407658904787461708366277826299907755098906401572924693577;
    uint256 constant IC13y = 4934695165215622276150654787835957226642971898337903847784403105469350338489;
    
    uint256 constant IC14x = 15689090165902786293180027918393459760409744212515685692196249143899509510752;
    uint256 constant IC14y = 3350855648286374869468344335554285942353338744460450430950096250158129106648;
    
    uint256 constant IC15x = 4429805213139758567271578173825557841206643301967562440474335481996345598416;
    uint256 constant IC15y = 7137016790396913246953505994118438302068638628549600534139711284318487351227;
    
    uint256 constant IC16x = 14043114094291186444114330882742868054459084482311233209417848574090502666158;
    uint256 constant IC16y = 637257868921544768107879150603946767398126179512261852097726930860790246857;
    
    uint256 constant IC17x = 2071394959917144457205134154077908594540769100989338796595899815870997025377;
    uint256 constant IC17y = 8719875791775700938338995885532513332689970969421778568689466164032279127522;
    
    uint256 constant IC18x = 7962532234229821740419371165705383293400440182246817429709053714568865617350;
    uint256 constant IC18y = 18555579961877759006256984621849002878952041566911120671547112823428285801861;
    
    uint256 constant IC19x = 20261658178305367975034683199224411633955261817353554614314063814072108491877;
    uint256 constant IC19y = 7696885342912215567875284434565322692692166445852135933977393079384131715123;
    
    uint256 constant IC20x = 8812746762557417508865096483639831850558738836851981610634382033999855097394;
    uint256 constant IC20y = 5081091420975335200783376439626526532366300542316332792643074756662855166509;
    
    uint256 constant IC21x = 4883664017045903580362190006869811303896660667779252301931731863681759467012;
    uint256 constant IC21y = 1244676417978435208005431124542860504049330021274423149460684029220733208503;
    
    uint256 constant IC22x = 4120643517720156438641553219526041737252652630892907426593892839620990622408;
    uint256 constant IC22y = 2499606955371812207631359294233113083377376905806837589943650744724724626946;
    
    uint256 constant IC23x = 256978535571982263932067841328997264670250830519625603965950102618133601058;
    uint256 constant IC23y = 11933235653551638444607355129610910432031527710719425755847083579868848487979;
    
    uint256 constant IC24x = 1611214023155892736431451505772729333465600371517853504848746696647185061692;
    uint256 constant IC24y = 17061762424718350448547498520741662168551340693397614600114346801549356419698;
    
    uint256 constant IC25x = 7735336144605124762131469920000599334001584524883371254243783303985508862189;
    uint256 constant IC25y = 11048660467339499167784748289335941703717689086348258583968016637198170897981;
    
    uint256 constant IC26x = 398244030195687501751198357095056849495322476602093051758040545260421865450;
    uint256 constant IC26y = 20171790643022449663845633679164848268771627642645890730026018544376671804846;
    
    uint256 constant IC27x = 17319087154402815714660647741575302598082413215167624155337105113199163436260;
    uint256 constant IC27y = 13626394357352204206396799434338179994144476000332774064443993107093067188000;
    
    uint256 constant IC28x = 14655856205697670537697015906622856934523464082277118326216884166944322605893;
    uint256 constant IC28y = 7385363599087515369754849436820153407726511556544463487832810338600237010444;
    
 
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
