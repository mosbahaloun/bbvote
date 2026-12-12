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

contract RegisterVerifier {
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
    uint256 constant deltax1 = 1794128322318899936262291380151039712285666341447391530192113709692486205741;
    uint256 constant deltax2 = 17261283684998193782438565478553670130645250665590060006230489884623205456896;
    uint256 constant deltay1 = 3016498319459536696275117267834221849369811167738206479876390510592292950124;
    uint256 constant deltay2 = 867030468959189308787167686515957345456271771391110308668343631889802364507;

    
    uint256 constant IC0x = 8113161183747321383975294572790492659770618072726884010240425945300773022142;
    uint256 constant IC0y = 17855932839427870915085617764447763610045676934569794644969686248105976823622;
    
    uint256 constant IC1x = 9435439577010932190085275398599991391145894874715966676027677635993620562858;
    uint256 constant IC1y = 6355177804191641686022238167556069362613848454472759892432210385454141919499;
    
    uint256 constant IC2x = 12281215610430027058541142733590071314982897554786053092489147228891199715436;
    uint256 constant IC2y = 13125015647999776238692915604975226617782390585912792098565628285441157092434;
    
    uint256 constant IC3x = 4711080010449872033885407972680614621781570014233564218033598645002410244200;
    uint256 constant IC3y = 20133114394992278043429353376892354028455548516695762818874348085289968858492;
    
    uint256 constant IC4x = 11772240995435704792225272581645947945796863973923221840364367701046002805974;
    uint256 constant IC4y = 4315262223828301117487254869996371688052085697354700462307021564229565918514;
    
    uint256 constant IC5x = 2022533242233851606367975888405738695365306715344540184066006325248146510350;
    uint256 constant IC5y = 13932511695621935166346266777082968457883749779109685459588638052530825310674;
    
    uint256 constant IC6x = 13659651043800112366571038906313941264758848334641542372316560326412041590143;
    uint256 constant IC6y = 12615375850163490413240881068903443769680460635109623938419563536325763266594;
    
    uint256 constant IC7x = 14253914967520786586363525712561926912166595251399447474403708019555256601452;
    uint256 constant IC7y = 19432827519889978276371091476143644781123289140851189714752713337915064710769;
    
    uint256 constant IC8x = 14181919990293119697115251330800593739938295959290892868686323389278843549455;
    uint256 constant IC8y = 11607661155911709786023088668610214187528653361861405464365001485160628838637;
    
    uint256 constant IC9x = 14106781373926593141868947884308931688656117562740672224789339553705736323092;
    uint256 constant IC9y = 1106870056062928168465139223277304838278126624830556547754881753279988657479;
    
    uint256 constant IC10x = 20246851992734829469088730939220358451419012684584044005321105792148693058481;
    uint256 constant IC10y = 2553988080389912215683710761788648284853465465272110508101969390369151754269;
    
    uint256 constant IC11x = 9376222394226486869436604799491932539222246261973972471285459501687303737988;
    uint256 constant IC11y = 1791280515263208448958953611348854363995118024967938192925776576027203983298;
    
    uint256 constant IC12x = 6975418858462956136585820166214668654048309923906333141267069440480771927402;
    uint256 constant IC12y = 18092486226460883778399122011826655134158722089835023923860653900327098333167;
    
    uint256 constant IC13x = 20535909814680687822495725160573580096282331556101609262819201317367017555127;
    uint256 constant IC13y = 5130723322924058962678181971298581041489130909300969906199679933682341534495;
    
    uint256 constant IC14x = 1410465655846291388826533543052598210436288533516823063830047355101897786085;
    uint256 constant IC14y = 1098857122140734772347373452066351071920559402936648348831881057381593080483;
    
    uint256 constant IC15x = 7032480466427300805754913982320472728253109888837649288422800480561435594934;
    uint256 constant IC15y = 21606874671400270298609370416215731563110999548377013104596486212955675115400;
    
    uint256 constant IC16x = 11602818080943438856389388694565230856886303640225238099788920292323613350844;
    uint256 constant IC16y = 12434958340928056721828977398843177821130431159654550752855177513297848504519;
    
    uint256 constant IC17x = 9065107419777583854789170431202294252135235967842059297947576662945559759104;
    uint256 constant IC17y = 3351954514948492115074030191650003508563055636813927821596766651203412468010;
    
    uint256 constant IC18x = 15346761972389718776189511821952918243365693016026905990126691442438689052586;
    uint256 constant IC18y = 21804257460622083846624832350581581171003019379956300567209521646157859390716;
    
    uint256 constant IC19x = 8754036517828972335449442018523614711095221520401788600048654909971990437740;
    uint256 constant IC19y = 3484776710630142142536381916600433656130805957627227708643001425627575130959;
    
 
    // Memory data
    uint16 constant pVk = 0;
    uint16 constant pPairing = 128;

    uint16 constant pLastMem = 896;

    function verifyProof(uint[2] calldata _pA, uint[2][2] calldata _pB, uint[2] calldata _pC, uint[19] calldata _pubSignals) public view returns (bool) {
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
            

            // Validate all evaluations
            let isValid := checkPairing(_pA, _pB, _pC, _pubSignals, pMem)

            mstore(0, isValid)
             return(0, 0x20)
         }
     }
 }
