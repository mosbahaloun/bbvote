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

contract PartialDecVerifier {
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
    uint256 constant deltax1 = 19472086814695278985290609157924451201294848823737228224334717687121450629725;
    uint256 constant deltax2 = 18746894163087092709579770350032573398397986339593173670231884407668547341213;
    uint256 constant deltay1 = 19634443779586575582573563799239330319620475176916468901528656717519828708856;
    uint256 constant deltay2 = 19736091561668802049682345039157705029649554170794981430201219776556690925564;

    
    uint256 constant IC0x = 1713781414182291710148879558290194012096267473670790161411045802408100343282;
    uint256 constant IC0y = 17971329227688867482854395245453521035403397997516526401909377422222608243387;
    
    uint256 constant IC1x = 16482699246547336595607806673332285956503519466792412262714637829487805986522;
    uint256 constant IC1y = 4226680741384522079433427799575847579439082291275035175623946789961252836158;
    
    uint256 constant IC2x = 8549179157525349875050566855404811754592125699286452567960823065750327881798;
    uint256 constant IC2y = 14283354645405927303255046085820168268873352604775275199579939594982532713211;
    
    uint256 constant IC3x = 1401264563244038917380106696774075581714158216374991064147949302636252675916;
    uint256 constant IC3y = 19885448585899287202801841540965634060682973863594408092084828846206583236986;
    
    uint256 constant IC4x = 12384124530727311075189045487805235514669184857800502858843831995429783926273;
    uint256 constant IC4y = 748131256311621950741710240322797340559345987993319220325827215772805688927;
    
    uint256 constant IC5x = 501874094447289851392359185851952960201811486601338035414849140878731018217;
    uint256 constant IC5y = 13666441368436961488871146632468249899155090556306220109030726988375331827711;
    
    uint256 constant IC6x = 20903577897225723725742070737559845173516825583142178665037740244447015013728;
    uint256 constant IC6y = 15915831378217317968073692700603182268501020015280244425487856792358234745297;
    
    uint256 constant IC7x = 6438255411898477039888799162906819448726379189310253768955416945225556136054;
    uint256 constant IC7y = 2305615252690780470958500710117926407849160601477604806912169694405043612927;
    
    uint256 constant IC8x = 917440817653963660138398279604019866509807308269978047000874395152201171297;
    uint256 constant IC8y = 9305430922575000302999122550958653332339885421097655394392058354536950911164;
    
    uint256 constant IC9x = 4780477606131081323838963064780419361973948036587386378285237634177112354397;
    uint256 constant IC9y = 9162206905386104221288202110752034436304185948827654232650807414336425555307;
    
    uint256 constant IC10x = 18066431708758651022925421430662290810994190932949781649879998666735338213468;
    uint256 constant IC10y = 3992995221604944839503812645723512758879162544708452825715605285896840632063;
    
    uint256 constant IC11x = 3585789773694705452098309979709933099399649030562617772438688442023035840756;
    uint256 constant IC11y = 10156432952737426388348057465313114083847292578256965775446219045858767178303;
    
    uint256 constant IC12x = 20978376954584433857250621194152534255956257189156179116583042438671957746011;
    uint256 constant IC12y = 717438119572122121880280760428439051249301858097026525599550271013033891698;
    
    uint256 constant IC13x = 19781132934853059407692751425353110362859893290796061668331591057986441119601;
    uint256 constant IC13y = 10157187372309820047482840688248242137150860276740237474728449542759039940761;
    
    uint256 constant IC14x = 7483354711001575500183070943228179213947199205705281180167179922365003166430;
    uint256 constant IC14y = 11084717923905106500989897410976356365119132718588864696615266306153621837213;
    
    uint256 constant IC15x = 21792658730347276151544353252591041753571132693308503245496990067773173785954;
    uint256 constant IC15y = 21314579448235844979503685678734499056951448149516735997102288922454270739171;
    
    uint256 constant IC16x = 9121109187381249008054060316048113935283401566890885676139570051555538223818;
    uint256 constant IC16y = 17632538493371255461773758631584176775705273816769599436870595841540063698915;
    
    uint256 constant IC17x = 12131018124630244293285528616558496424041620336772008961610212517283490714599;
    uint256 constant IC17y = 13788971044657805941704898264307717730111620385225673318740693219489615100858;
    
    uint256 constant IC18x = 16957793378671177982249696123630589005941872302212364818875232932854691281494;
    uint256 constant IC18y = 13737449169910533885691876466774696977177035551188052657741566984777811981739;
    
    uint256 constant IC19x = 2184831654047740413508746201340929493262681039211185824799607961879151737548;
    uint256 constant IC19y = 16610333824482909504448067854471058138813680086699244262628037519566031439349;
    
    uint256 constant IC20x = 5741595456843893558317737792483204953939783918037277111792766200660347896704;
    uint256 constant IC20y = 11689056695311321709885769418707082523616535266213855571729874438095030834577;
    
    uint256 constant IC21x = 11752587936253715238216916518921688592751350961467091777488252725527056822855;
    uint256 constant IC21y = 6518060441175602961410505596948387177593151725585364507555241222289885799095;
    
    uint256 constant IC22x = 4925736631046248233835091772388969056762608694809744992502000061315243340051;
    uint256 constant IC22y = 18655087555595601890547574515771305785923811668669808202565051264386547011345;
    
 
    // Memory data
    uint16 constant pVk = 0;
    uint16 constant pPairing = 128;

    uint16 constant pLastMem = 896;

    function verifyProof(uint[2] calldata _pA, uint[2][2] calldata _pB, uint[2] calldata _pC, uint[22] calldata _pubSignals) public view returns (bool) {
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
            

            // Validate all evaluations
            let isValid := checkPairing(_pA, _pB, _pC, _pubSignals, pMem)

            mstore(0, isValid)
             return(0, 0x20)
         }
     }
 }
