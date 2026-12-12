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

contract CombineVerifier {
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
    uint256 constant deltax1 = 540850573051247514538809953644774509608783081082138158751226712144950343538;
    uint256 constant deltax2 = 13884752877385095963542170483928610282075268102145914746919394150556222340528;
    uint256 constant deltay1 = 18192362416571986142085357562983939215108315815884469499603127096615080517094;
    uint256 constant deltay2 = 20254602886547170621684732102567025557690882767394392032484388290169227737074;

    
    uint256 constant IC0x = 13324963641908066576720877656020308957794667211759714675975025042360357491666;
    uint256 constant IC0y = 7897827193599367887016327170343385004024584635686483269481084862871811319494;
    
    uint256 constant IC1x = 14058800693557094713264906402358936272720720051138280583827285345386333185384;
    uint256 constant IC1y = 11318306921644746112434311280371618870741829126885623902196553448341127252230;
    
    uint256 constant IC2x = 11257383250602140618239948020509831146046527617331825850855302337452186457727;
    uint256 constant IC2y = 4668654787334699344294394330495218576292116321637293831104005904790578498007;
    
    uint256 constant IC3x = 21861159347429792328059846055160280955250439538023171914861114640617322164821;
    uint256 constant IC3y = 13198703541621412244733090503427339129241567381592056112463467144769798843214;
    
    uint256 constant IC4x = 18613025114955662679214887452468327965101385094434328158411560048321103181961;
    uint256 constant IC4y = 609216475218861335781175552613191707955186958694903798938279589720456427759;
    
    uint256 constant IC5x = 1246374012645536059081395697827346522847085746559543025363796063683559538986;
    uint256 constant IC5y = 4383893877136917937572000281844094029026015843851777114339680536933177694199;
    
    uint256 constant IC6x = 1321792155900632922763050497614926506279222344942259337352549920740109444886;
    uint256 constant IC6y = 1365271474152831704564623457163283385831760989489664063562609308190315995458;
    
    uint256 constant IC7x = 5336625939665585362033005884208607240989816197350614093447526945581690738426;
    uint256 constant IC7y = 18991270182620035580765861077303352874619087674015414131529619639097155712265;
    
    uint256 constant IC8x = 17276180288670850153206417645348025415006972503278810656716956239063978788453;
    uint256 constant IC8y = 14595796416874270048433273546316427832843958458260183156519321641769421795982;
    
    uint256 constant IC9x = 20192616097935155287213594783828320471481992577101563150353478876119421838556;
    uint256 constant IC9y = 7329385718436180573225097181735365202905839057272963062543367555367571864143;
    
    uint256 constant IC10x = 17800671295422724248685061241792234772761923888786617718930418667709702223653;
    uint256 constant IC10y = 4774917369162247752598517205918098109392217429843838181805867341138362038016;
    
    uint256 constant IC11x = 12445640514749967982680096054459042826485570660634223714936513684277409003401;
    uint256 constant IC11y = 11990361918380218132523894001673098660773191265234012169618767344609006640580;
    
    uint256 constant IC12x = 20117461079024514152732605208051845918872878953969917886314790760697052000948;
    uint256 constant IC12y = 20848504370403310375117725641308038579016678265332332877611846831855398210209;
    
    uint256 constant IC13x = 3573404382524286985903939543123995597611625459510986140023914884678172120166;
    uint256 constant IC13y = 2711733649922927713664968072355821717633782508803896567404560335836084739256;
    
    uint256 constant IC14x = 2947705791942155115784703918937424523212530528241349649084143056185818750991;
    uint256 constant IC14y = 15345315016157563421843850214267919029659285454697916354953455853141142029352;
    
    uint256 constant IC15x = 8639339000885805665721177363149692891018532883125004811144359707565238020587;
    uint256 constant IC15y = 8867190524451997331041118389491423254570777265130510365955098617914447537432;
    
    uint256 constant IC16x = 21824292881111409646203627803744747863521101442965308463976012275464101321634;
    uint256 constant IC16y = 10175464847881856150197311068290748787605385129910919042868899258646327696289;
    
    uint256 constant IC17x = 19581126571427124533102576729467974369569251264218567661889916858152367657258;
    uint256 constant IC17y = 20426669907633793222541204901847838639093304450082817899253409749518218919631;
    
    uint256 constant IC18x = 21698465491283945435547858117489112756165671907774049056324816812892865605366;
    uint256 constant IC18y = 16883449311361028844118420059565849166077707586955011732987545710397778231758;
    
    uint256 constant IC19x = 2535061047938259322319632862151814970436409652888245397588161145108034883113;
    uint256 constant IC19y = 9949554634895225438363275655690286145260111359686858520298623897463685312625;
    
    uint256 constant IC20x = 10371645926925632442359053682160742431705533423792058269153886477714779930323;
    uint256 constant IC20y = 20653922172906126207464306300620414712731906208814172934623208828242171067731;
    
    uint256 constant IC21x = 12010100706526764828592300481231661296912005299049087241454605454544828743013;
    uint256 constant IC21y = 19927478817537397289300173189983476373809701941223935399363035323531471869242;
    
    uint256 constant IC22x = 20399145662611005441541211332982909776406485082415564977911142985097676738950;
    uint256 constant IC22y = 12949810451605792883274740057397317279027720276350937740783748145192658634558;
    
    uint256 constant IC23x = 11077503101445571682228042977162541597979143422764063702670227214059431375646;
    uint256 constant IC23y = 9026197188476278832815142444423583301267265037564883240947098180361626143296;
    
    uint256 constant IC24x = 17091511557355824808892826207897729042993498508472967870404285859363184369423;
    uint256 constant IC24y = 21807624516727192850526876854903157834974153329609807450884646296876527612111;
    
    uint256 constant IC25x = 14441514181373064931080921122061530256024974918077154347374495602861871046723;
    uint256 constant IC25y = 10891321019167208126859705726900439991827637312719102965699577274595498901478;
    
    uint256 constant IC26x = 19437172822606171973871892321122409795324240883773580921805056202374804639627;
    uint256 constant IC26y = 8641965365207295786419420368600360676877788410621611680957823070613152082873;
    
    uint256 constant IC27x = 15282051502789558643602782399831106465493055989800006659802268925630096310733;
    uint256 constant IC27y = 18499102430917701029811074200302075604594459261329200507055960505426411373466;
    
    uint256 constant IC28x = 15984827428381001340867541164700225323343808235890531774292240562159692911035;
    uint256 constant IC28y = 15585226284245098773448896438973850304724785495601624666496902467734254297569;
    
    uint256 constant IC29x = 3628048335298606048323836436080940916410614534250303842796204275975513476243;
    uint256 constant IC29y = 20231679373148557050210756662831341379489361837245067707420082583508386532655;
    
    uint256 constant IC30x = 11621892275920084261855829404659544916188373408862560376486881331123704455125;
    uint256 constant IC30y = 18182514284580392122567192676730738764141007952749975571613406753073509807300;
    
    uint256 constant IC31x = 8733702481999029095557524788734396474723216327269994073104937588723485946768;
    uint256 constant IC31y = 17841154786547164990712805108738218893567322658420997397004416489609097854150;
    
    uint256 constant IC32x = 1048910615603579736161283128545208184212255893594689347004979835568456228499;
    uint256 constant IC32y = 17970471311370289237122259718741399913877779637835195233385644701051361991619;
    
    uint256 constant IC33x = 10682476485712766785818375188244265271747102558651333927585787132631828345267;
    uint256 constant IC33y = 16939440845237757617199306747736644943486205868191253641421010769348499494775;
    
    uint256 constant IC34x = 6872049601400131215221727844079817722204259720173861456281356431640150338301;
    uint256 constant IC34y = 5720984535306575851375585067822838176155488161747654517819685235241740395274;
    
    uint256 constant IC35x = 10999042238715704217325354889978180020070372682163290341405197465345141273382;
    uint256 constant IC35y = 9472035919036996103803613181579990751670372883924797177046560436710943295379;
    
    uint256 constant IC36x = 21589009929143109021459680505339259639660898828739319734573212319374577931224;
    uint256 constant IC36y = 15918336566282866645209713375738274246209682143452221680084655897041408378119;
    
    uint256 constant IC37x = 43612180684892629569725584332067362883697349756738386409326928007358772053;
    uint256 constant IC37y = 16583583201633811959396681149400389785123884286818565961991480903288736845576;
    
    uint256 constant IC38x = 8654164521998436931664017237934091130116987505673628430295896531216058007324;
    uint256 constant IC38y = 6466352536866689074346149275981069494071107028987790346649868282511473753995;
    
    uint256 constant IC39x = 15333365748076571691511899048858036720762522364417880118139973896265080118289;
    uint256 constant IC39y = 3396368235190983471835943658588290687038544768932028207017750223733333302083;
    
    uint256 constant IC40x = 13199543929743874591925172083541959551599288150137940450483146020727663352546;
    uint256 constant IC40y = 19853172550171579896431464165604412775201583511959304195894720679118223078445;
    
    uint256 constant IC41x = 15915236194696545014191630316299810416308859926076378738255799113617043889483;
    uint256 constant IC41y = 11378691041839223067441066147207983009633812460381467732313927313578108152643;
    
    uint256 constant IC42x = 19281699847233074099191456865038695360282662160226201663586570442130666751680;
    uint256 constant IC42y = 8699634973926743509909934022693466746266816715926144386951324564980911310323;
    
    uint256 constant IC43x = 3304368207704490835852356199945362351650942649984194109025246411306738845472;
    uint256 constant IC43y = 3638819992847823644567056677788651929936476470650442480306945237432890452955;
    
    uint256 constant IC44x = 7765605801173483415565858870539218688128296598065744845789610829662658606548;
    uint256 constant IC44y = 12266575507809065771914285826422447682915324668021280026469658979986263822311;
    
    uint256 constant IC45x = 13388093074670637736308243520642439765671449214661853243834337212568385487047;
    uint256 constant IC45y = 10148051059158289228111734269648634750211039746682702723611479911143666358921;
    
    uint256 constant IC46x = 9816288735107816774935481942567187040507779698979893451060213121028003254745;
    uint256 constant IC46y = 13265615420362017349400469604580266440279955143438702270246440334285678622442;
    
    uint256 constant IC47x = 21220610500051555267595508888018570802175269947193470108918595465858954252596;
    uint256 constant IC47y = 12807345152405618209230067185389935402591440210153688895009881929603879957568;
    
    uint256 constant IC48x = 13526580642067756093738017270314649175617092607893605435324011850664508712655;
    uint256 constant IC48y = 18622964964529988213281059862061981827383976095111052718268773034498484912039;
    
 
    // Memory data
    uint16 constant pVk = 0;
    uint16 constant pPairing = 128;

    uint16 constant pLastMem = 896;

    function verifyProof(uint[2] calldata _pA, uint[2][2] calldata _pB, uint[2] calldata _pC, uint[48] calldata _pubSignals) public view returns (bool) {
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
                
                g1_mulAccC(_pVk, IC29x, IC29y, calldataload(add(pubSignals, 896)))
                
                g1_mulAccC(_pVk, IC30x, IC30y, calldataload(add(pubSignals, 928)))
                
                g1_mulAccC(_pVk, IC31x, IC31y, calldataload(add(pubSignals, 960)))
                
                g1_mulAccC(_pVk, IC32x, IC32y, calldataload(add(pubSignals, 992)))
                
                g1_mulAccC(_pVk, IC33x, IC33y, calldataload(add(pubSignals, 1024)))
                
                g1_mulAccC(_pVk, IC34x, IC34y, calldataload(add(pubSignals, 1056)))
                
                g1_mulAccC(_pVk, IC35x, IC35y, calldataload(add(pubSignals, 1088)))
                
                g1_mulAccC(_pVk, IC36x, IC36y, calldataload(add(pubSignals, 1120)))
                
                g1_mulAccC(_pVk, IC37x, IC37y, calldataload(add(pubSignals, 1152)))
                
                g1_mulAccC(_pVk, IC38x, IC38y, calldataload(add(pubSignals, 1184)))
                
                g1_mulAccC(_pVk, IC39x, IC39y, calldataload(add(pubSignals, 1216)))
                
                g1_mulAccC(_pVk, IC40x, IC40y, calldataload(add(pubSignals, 1248)))
                
                g1_mulAccC(_pVk, IC41x, IC41y, calldataload(add(pubSignals, 1280)))
                
                g1_mulAccC(_pVk, IC42x, IC42y, calldataload(add(pubSignals, 1312)))
                
                g1_mulAccC(_pVk, IC43x, IC43y, calldataload(add(pubSignals, 1344)))
                
                g1_mulAccC(_pVk, IC44x, IC44y, calldataload(add(pubSignals, 1376)))
                
                g1_mulAccC(_pVk, IC45x, IC45y, calldataload(add(pubSignals, 1408)))
                
                g1_mulAccC(_pVk, IC46x, IC46y, calldataload(add(pubSignals, 1440)))
                
                g1_mulAccC(_pVk, IC47x, IC47y, calldataload(add(pubSignals, 1472)))
                
                g1_mulAccC(_pVk, IC48x, IC48y, calldataload(add(pubSignals, 1504)))
                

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
            
            checkField(calldataload(add(_pubSignals, 896)))
            
            checkField(calldataload(add(_pubSignals, 928)))
            
            checkField(calldataload(add(_pubSignals, 960)))
            
            checkField(calldataload(add(_pubSignals, 992)))
            
            checkField(calldataload(add(_pubSignals, 1024)))
            
            checkField(calldataload(add(_pubSignals, 1056)))
            
            checkField(calldataload(add(_pubSignals, 1088)))
            
            checkField(calldataload(add(_pubSignals, 1120)))
            
            checkField(calldataload(add(_pubSignals, 1152)))
            
            checkField(calldataload(add(_pubSignals, 1184)))
            
            checkField(calldataload(add(_pubSignals, 1216)))
            
            checkField(calldataload(add(_pubSignals, 1248)))
            
            checkField(calldataload(add(_pubSignals, 1280)))
            
            checkField(calldataload(add(_pubSignals, 1312)))
            
            checkField(calldataload(add(_pubSignals, 1344)))
            
            checkField(calldataload(add(_pubSignals, 1376)))
            
            checkField(calldataload(add(_pubSignals, 1408)))
            
            checkField(calldataload(add(_pubSignals, 1440)))
            
            checkField(calldataload(add(_pubSignals, 1472)))
            
            checkField(calldataload(add(_pubSignals, 1504)))
            

            // Validate all evaluations
            let isValid := checkPairing(_pA, _pB, _pC, _pubSignals, pMem)

            mstore(0, isValid)
             return(0, 0x20)
         }
     }
 }
