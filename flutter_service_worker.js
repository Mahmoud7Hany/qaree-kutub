'use strict';
const MANIFEST = 'flutter-app-manifest';
const TEMP = 'flutter-temp-cache';
const CACHE_NAME = 'flutter-app-cache';

const RESOURCES = {"favicon.png": "cc5c6657c8097c2f16c0516d3a754f8b",
"canvaskit/chromium/canvaskit.js.symbols": "a012ed99ccba193cf96bb2643003f6fc",
"canvaskit/chromium/canvaskit.js": "671c6b4f8fcc199dcc551c7bb125f239",
"canvaskit/chromium/canvaskit.wasm": "b1ac05b29c127d86df4bcfbf50dd902a",
"canvaskit/canvaskit.js.symbols": "48c83a2ce573d9692e8d970e288d75f7",
"canvaskit/skwasm.js": "694fda5704053957c2594de355805228",
"canvaskit/skwasm.wasm": "9f0c0c02b82a910d12ce0543ec130e60",
"canvaskit/skwasm.worker.js": "89990e8c92bcb123999aa81f7e203b1c",
"canvaskit/skwasm.js.symbols": "262f4827a1317abb59d71d6c587a93e2",
"canvaskit/canvaskit.js": "66177750aff65a66cb07bb44b8c6422b",
"canvaskit/canvaskit.wasm": "1f237a213d7370cf95f443d896176460",
".git/info/exclude": "036208b4a1ab4a235d75c181e685e5a3",
".git/HEAD": "4cf2d64e44205fe628ddd534e1151b58",
".git/config": "5b603c2c0801a9ded3b79159fc38b404",
".git/refs/heads/master": "126e381637019ec9783ebfbe1fdb80ef",
".git/COMMIT_EDITMSG": "1f13546d030821a691993c39b58676e3",
".git/objects/d9/a9479843eda25fb0a8fd69fb302740813d925f": "d91bd787748c61fdfb8423af5acaff74",
".git/objects/d8/29a231015161e107123e211d4a78110daab6bf": "41a311f6897bc24116b71dbf99ff41ad",
".git/objects/d7/af99b5e2ae9a21d534f1965c35a2b572143322": "851809c4a3eec7d1f11e1739f267ad9f",
".git/objects/d7/623b500232b6e62f29c2c232e6c2469a527314": "407664fd56795e3a257c24a4954e5b13",
".git/objects/d7/68bf811ffeb0d794b732a82940fa1442af499f": "92af76be3a1d5f8ff3d1cfb28dc3b956",
".git/objects/d5/be5446aa40898742183202ce0624b8acee5234": "2c123868bf62b6afc9774f830b67524e",
".git/objects/d5/db27c5cf1f5b0e66e16f6314d042a4ef707222": "4278574d2775a1e21ff21d49bba79239",
".git/objects/d5/bb50b3c3bc534b51ba035a5e8495ba7af5025b": "81d30e6f235d2cd1960b1a0d917b3043",
".git/objects/d4/3532a2348cc9c26053ddb5802f0e5d4b8abc05": "3dad9b209346b1723bb2cc68e7e42a44",
".git/objects/d3/53ca256b54236a4acefafdbc08e5b719892014": "8c4f574befca871410a2a1ebe05da434",
".git/objects/d0/23371979cf1e985205df19078051c10de0a82d": "700b71074bad7afee32068791dec7442",
".git/objects/d0/8e0cc5d98b2d933ab848c69dd6c504fbf1787d": "610853e1a37923570adfe07302b8af93",
".git/objects/5c/b0af687ee20a10ecc367892ae49d7b1e74acd1": "fe48139480f4098b68d7f3efaf50ec94",
".git/objects/5c/75372aea2891fb08a789f025d37252a1c441dc": "423ac4c20bf50d0580ad6ad97d81223d",
".git/objects/5c/803d757bd4fe8caaa1b4750ae1d293ea9d33e3": "96d22ee511445b3b83148db1cd7a36df",
".git/objects/5b/4b65cc6292a5ba7d89e976565bf08814bb88b6": "8db9cc3c48042fcdf71b532e77381330",
".git/objects/5b/d6228ce62ec10f00316b136663ed6b60ebf9e5": "b4c38326324ebc5591693855383e31a6",
".git/objects/5b/2d67300ca2b2309dafd75baa45fb013f18cc62": "5528893ab67756249d4fa19040418cd8",
".git/objects/6a/e2f0b6b7238adc67bd9231668d9853ea3c8e1e": "32f1c0357d80b21a38715f737a85811e",
".git/objects/7a/8713539491f51c52ba3a1525d181efd32c1f0f": "a974d38a69bd6e5f8f9eeed5c3bf17fc",
".git/objects/7a/7c183228dfdc5c236b7914ca68298520ac60a1": "b196e7aad4821f9886cc56860caaf904",
".git/objects/7a/83d53ae70ca3d81cda827cc224ec8c5efa4f17": "6733de45133350bfac9290d8f37e05ac",
".git/objects/1b/1a64f50d204b03ef0c5575233687830a1b053a": "554339b6690ac0067b33f4a2054528ec",
".git/objects/3d/a0a1c62f19f720590b54fc1de7b027af100945": "3a8695f5201280bad0443745cf29ab37",
".git/objects/3d/5bf6fb4ef94b452ed1ef0df926fc2bee55e973": "f1b246e43fd86af8e761e9d7cfce24da",
".git/objects/6b/e909fbf40b23748412f0ea89bf0fae827ed976": "5f118419157d9534688915220cc803f7",
".git/objects/0c/2c5b369b9d1ce63a4cc6184ffdb7af07916de3": "8f807a3b0a9e92b7b82f92c4ccb3fffe",
".git/objects/0c/df6bed6d450473f92e691e9015e4028113607e": "fdb9f4a2b3df9075c8b0f1eede038cf2",
".git/objects/1a/b18a14367cf31113eddf5ae15d9fb3549f39ab": "9e47d8b42dd27bd88634c8a37f5183cf",
".git/objects/1a/393a51e079d1b5e7898423463fac5e87170da2": "30123c5358848c9cbb52fba1c6297856",
".git/objects/7b/56651f52f6318a5b1bdfad05cf1a975806adaa": "5fa66e75af457b140fbd4cbaf84c7bb3",
".git/objects/7b/24ea4629d0d4cc9f0cd5852edde324156ef0b1": "1983be5e5276048a1e092df7fcd2f8c5",
".git/objects/2f/816d320f08b8671498299c4d00e4564d2ece6c": "4c14366e477464aa6e8750067b47db54",
".git/objects/8b/4e5eb79980fba582d58908418a2c117db24679": "2a3b059d6e9d872f89c63dada402d39c",
".git/objects/8b/4ae18fd3efdbe020e4e1407d2f65125085a71a": "aa0d57d5e21eefa63e1536ad862fafb0",
".git/objects/3c/97418a9c38b670d7fe857ffda12318f836519f": "b45c91c779532128cb8e8fd8470f7448",
".git/objects/2d/4f87d5035f03485616d4986b6373fa0820d0af": "2f5119c78fa6c3c47f4189d8e541db98",
".git/objects/2d/dd2781e2b49cf683c52bd38dd5198e814f9266": "5d8d2244fbba56738e6763a186ac1039",
".git/objects/4a/637512d599bca9bc9a384d5893ddcd985d4e40": "f73dcaf59a8bdd1bd8e6ad6478e566eb",
".git/objects/0e/96d0e228e0608f77f035655140c6a235d4ea56": "3705d2d084800ba6151ddb9ef627ffa3",
".git/objects/0e/7b21f0a612b1acc41c1b23ad0060da539eaf2b": "023ebdf86029f6f103cdfa2955f6ceeb",
".git/objects/4b/8ec7fcef466bc4090dc13c8edb354cb94d0b67": "c569d09451ba7ea8c8a375e21cc4df9d",
".git/objects/4b/4e2d32294538b5093ed3870bb9de37abf21599": "8933ee2be62861374179dd9953df0fde",
".git/objects/6f/f8674af772af896d7d33c7addc37c57822f8a2": "a4dd4c30c196c6933c6743e477fe4723",
".git/objects/2b/572b50a47f09a51c777efabcaf6a9e3faa26c2": "3c72929656aaec7c9e05dbdc5221d2be",
".git/objects/6e/fea6b9c5a03b3453a524a7ef2ecaa983e7b22b": "72a59c27dcc61fedb86fc8e157005042",
".git/objects/6e/f7857ad17cefc4ab714d209716002317c23baa": "e4a363c6c78da2b413421d1bbb8c2bf9",
".git/objects/1f/45b5bcaac804825befd9117111e700e8fcb782": "7a9d811fd6ce7c7455466153561fb479",
".git/objects/1f/b2fa2a2ecdf5abd6b7cbf2cb5f2ee4f0b11fe2": "649ecc8ce19424490a6f94177023c647",
".git/objects/2a/a95141f9f5802818e34b0aa626e34e7cfee805": "57739c1377810b6be3ceb521b67669d0",
".git/objects/3b/4ae25fa91e43a9c89f4ee7ced988ea7d5a42d7": "1e9b73635afa820547426bcb8b411fba",
".git/objects/3b/5cde44dbaf7f78c716c3705590ae28e9bed265": "8fa0b6345154796473180a37fb215c52",
".git/objects/1d/c9b7a21bc59b6540d55b3d8933e5a6ba9f8947": "0a29594f525adf1ea10b2ee5a4af2c6f",
".git/objects/1d/b9678581e81e9d6fda0dfcbd3a313fb296fc6f": "f8c9a19b52fc30ff82b9d9b6da791703",
".git/objects/6c/af4a83146a60a2db652647b9cfed5fb71bd97c": "e3ddb8f6a541a60755238353ab8b9a08",
".git/objects/6c/546001331cf4f2f68563229f994b55730dfdb1": "13aa0a25602481e47243db9777ee1694",
".git/objects/6c/0d71a2d04473870c60dc59342400fe1b4ccc48": "d74672f6c74cedfa6177f5445e52783e",
".git/objects/8d/fa76a58eb720dd1992c2cc9abf1dd4b39c5a66": "b1479498db17f4315f813820c43e3e49",
".git/objects/3a/7525f2996a1138fe67d2a0904bf5d214bfd22c": "ab6f2f6356cba61e57d5c10c2e18739d",
".git/objects/7d/30c0500520d563d0e5891c8f4781c61ddcca5e": "a2e7382e2d0d320cc747831e44527dfb",
".git/objects/7d/af56afabf65a4707d7bb06d829f56b247c9e80": "4e15701c5578820cbd48ae56743e9ac0",
".git/objects/59/442acafb613b0c090314379f9f4c2fa134a1a1": "42d5582f96ba787d52fa3014ddc31dc1",
".git/objects/49/99ca40412b66e87c56870c80cff32212483ee8": "5bc9d76c6646a1c84c2dc3402f6b8814",
".git/objects/69/7ab4a8e756204de9d089c8c136579973c9c0c6": "7ceff1434c1d6c06cf4dc7fc0d7ab4e4",
".git/objects/69/d79a2c2c2b00207ab27b68ebf4404aa17c6f2c": "a7ce61ab00a14a84cec7993ecd62cefb",
".git/objects/79/5fa73240a97857ea85b8d9c4568b09c31b7758": "ed4baea4863ceae46e358af144028ad2",
".git/objects/89/bff159ec62cc86b7c4a3258ee0455cab10b76a": "e2899cf17b4b277d7250e3c4fe384eec",
".git/objects/39/e89d3339c74cbe06e7e4f76d60bf3556b0d4b6": "176aba69e39d7a6731bf218dfa976a82",
".git/objects/39/189c54e363ebe2ea542addd6b629bdacd0e8e9": "d14d2b3862b75bfd6d8620f450d6284e",
".git/objects/09/eee10d4fb4b9fe1e70a1ee56825a207ae8034a": "29d924f7b83f5e72052efe0d5b8089ce",
".git/objects/09/0819a064533f20aa68f562275556397683ae81": "2c36747ca8e6b4762e69f6d865d9f7e6",
".git/objects/05/fff7e8254c995031783fb3b4892d58a6b176ac": "053616b1d4c68b50651e958fa5cb4324",
".git/objects/40/0d5b186c9951e294699e64671b9dde52c6f6a0": "f6bd3c7f9b239e8898bace6f9a7446b9",
".git/objects/82/1d6134d3feb843718058be593a1008645ceae9": "754f2428d3e77991d8e6b5cdfd0645b8",
".git/objects/83/c6bd7c4ff0abf4634765312b8a3026942d2b35": "76e74600777ac7c479899ee979a656b3",
".git/objects/83/1e80b5e7aa49018ddc36c4cb91f9009dd44587": "93bd51dafc35f9201a61250ab25d317a",
".git/objects/26/55fc70ae706c7ba52a5d647cbfdfad6072c697": "b593c412458f7e5012ab525662f13a2c",
".git/objects/04/0014cfc0880371c20a89212942727c5dc30a78": "ed2c9565bc54700df768d683582866f9",
".git/objects/12/8a14107750da2939d920c3e0802798c36f2e18": "f2cff158236b6cba5cb38e74dcff8e44",
".git/objects/12/242260905b0f82831f735be91e231d17a1a57d": "0b1413167d928237dc7c8fa7eb5bfc2a",
".git/objects/73/b99ff2fbca40e7ca5501f61e3f2f29c1fc1af6": "e2ac299c1a88bc75dd7aa46b8127dc63",
".git/objects/34/57c2770913963731993654c838df133deabbb3": "e31e9cbd93e5473d5ede5ce0af9378a2",
".git/objects/25/ef14ab4af42f4b70ccac76cddac8f3b22d8813": "5839ec98c9200137e045fc3e214e613b",
".git/objects/25/31ffcf41acc01338f781c845c7f50f62fcc84a": "904d59a9f13cb862a37eb7b4c6b22457",
".git/objects/70/bf90c0efb66da2a7aa19a820d766cfe3ef3183": "5e6de9e9521abd09e6bef221b061abf3",
".git/objects/70/7bb1065c76d69551c287141cb258519132ef8e": "266def5741a1f1ce2d1558abee284712",
".git/objects/11/d170c75ed8696f0705f9fb9f5afcf3b0aff4c9": "16e81cb33272d16fb089dd8ef30114e3",
".git/objects/11/ffa36df8404ab970df2a24b2d80b1dc6348436": "c4b1c3e9d531b1bba4b3b4f4ca95f29a",
".git/objects/38/f706699f395dcdad5c6ad93d1a9b6fe9f66c78": "d3a522a5f210a2a611db608f2c2425f8",
".git/objects/80/8a94f0fd9c3b3cb0267e5cfe4dced2e65ecb1c": "ce36aabfe48a04513fc29085cab1e9ea",
".git/objects/08/7dfc155860e65d2dc828dd432ffe88239fde23": "baa594107a62e5b90138e4b733018732",
".git/objects/08/32d0db2def1613c1c45aa4fe9156a1c6b7d589": "e05df183e5eeaddf39672a2516f9c41d",
".git/objects/06/16c37596fce6090a9d66e4722bfb27bea1fbf2": "5478ba939525533c2295e19dcab36c18",
".git/objects/61/7fb42606e0da99e00f3c1693b42e51fdf2fe91": "2586f8f81650367f5b52b37e8cf6297f",
".git/objects/61/d1d0cb001dd484630e52eb7e47eaabbdee62cd": "6699503b946ec03424080b053f858e8b",
".git/objects/37/077d01e26f9ee2427592f6deebb145d628e731": "ba72ccd1f928875ad2b65c77af19a875",
".git/objects/36/7ceb226ab1e33624b30512716a3b65feb5a100": "6cebdf4eb29cdea7f47543e9739034b9",
".git/objects/36/101083fa8fd22399728ccf533c48e830781de0": "74382755b909f99274a249a03895f65d",
".git/objects/07/5efb7054901b1022af68e723647769cbe1d556": "6b42b18ec62d50504864cb64d4d21d1c",
".git/objects/44/a8b8e41b111fcf913a963e318b98e7f6976886": "5014fdb68f6b941b7c134a717a3a2bc6",
".git/objects/67/61344639bcde069cf7133d52e127536dcdd037": "2374151440703ff9e9ce2b5b7afb9226",
".git/objects/23/59bc529d160857cce4c1d1bfca1322290205c1": "5fdc5b3838958dbd022202219b3a75aa",
".git/objects/31/0834512ffe49cbb7ca903abc2dc1aaa934e6f4": "c15cd0cce977cc58a2cf53ca16d5f699",
".git/objects/31/72308c79d57147cdbe05930228043faa48ca54": "a3b281b8c3c8c055b5e1b3a1175dbdcb",
".git/objects/31/450c97f640ff40bd79677cd3e97f4485453d9b": "3c46535b953b8ec0f7c2e6523fdac88e",
".git/objects/86/d8b8c79cfa3907281aa3f25a46f178b87aedfa": "aef11e6ecd6f7761c10ec777434b959b",
".git/objects/18/49d809a679e56414f4e18dce8ca3c41109e84e": "cf2a0acc268be75d6b33aac71a03fb13",
".git/objects/87/970dfb000bee9dd87b8b83bb5e159d6ae413ec": "7bfec23ba0e8b53307ece460de166fcf",
".git/objects/76/9d2142c03b10680800b3b6ae883e27fe04c5a2": "3c0424fe3f6979d1b354214e9d4d2eb8",
".git/objects/17/e983e77264c62ee149d1c8ec576a23e8f90eda": "c48645d63886cfa5a7d3514fcb143286",
".git/objects/78/946940d68cdd2ea1bec1230b1eb0b19b8d5deb": "0e0e618f1ad036f81e94683c6a5eef20",
".git/objects/78/0549de19de05b6cbea4ccd4737351bc9ff6104": "d4d4c4a2af54ae5d8bffc1bc195e0fec",
".git/objects/22/a27e4ddbe26664c57f778a864b6872f6c2ba03": "c001bd187bfeec1eaa49717732581448",
".git/objects/88/d1aba37950cd80cad653bbfd6b89435544d846": "d8f7b8466ced8d4fdce977df432efe27",
".git/objects/88/ec04af49d1e8ab6038e3b36dd28daf4dcf0119": "504a310076e4279aed0861a9cb1e4cc2",
".git/objects/84/37ac33771536813228e3f9c1cb6c35af3acc72": "2d1acf2cd1104b19d83204dafe5bd6a4",
".git/objects/84/0516208d35dcb4298847ab835e2ef84ada92fa": "36a4a870d8d9c1c623d8e1be329049da",
".git/objects/46/729bbf30f3b2f176492d907fb8ca3f6a1e3026": "b9a2f80f5a155da671e7e7266dee5927",
".git/objects/46/f6ba5967cdfb381f001eb1193f17b43d943962": "c42a9e5ebcc96dd0a646e40459741652",
".git/objects/46/aa9bffe576e9a8b714646aed7f9e1a4e99dfe2": "b1e97cd06a11aaec74d92e06e684985c",
".git/objects/03/a501477c91d8156723f0c274a37d397ed65bad": "aff81732a097d2e74a6b5013ebd5271c",
".git/objects/47/e054a961adb3d97caaa31c854d9b8ef4555bf9": "cad956c8abc01934cf88f9fcc4155c1d",
".git/objects/64/3f921b65819c9e8c80a97c51fc68a89053bd51": "39c3ae82f7c43203eda444b3f844195e",
".git/objects/21/f97f65b4a61adfa13f55d5a096ceab45eb485b": "98e57dd2ae6a80aab180301f5a54afc6",
".git/objects/32/aa3cae58a7432051fc105cc91fca4d95d1d011": "4f8558ca16d04c4f28116d3292ae263d",
".git/objects/32/58d4ad3a8ba7b2ee3f4f1cafb302cd1de31962": "d069d9a0630e4709614b3a708e1476a6",
".git/objects/85/2145890ede3dc04339de284993da270d62311d": "223f6102495574e4f8de654061c67b2c",
".git/objects/85/6a39233232244ba2497a38bdd13b2f0db12c82": "eef4643a9711cce94f555ae60fecd388",
".git/objects/02/f713bb838a8cd46f5b262c934d0edc8c6e8fe9": "b7af0157c445d84cf51fd703c6c14a70",
".git/objects/02/6adcaad4c56cb1989bd31cbcf3ad21f3965a17": "7f19392034a9856078e371640ff69e0e",
".git/objects/75/86525936cc5398b86d3752a4eb45b15825b25c": "8fe98110eacb3901a354b6b7a60f199c",
".git/objects/75/88cec83e271feb04e3c7f3a6ee3a4c153f2052": "fc4ac88c42fef82aad85672830cde2ff",
".git/objects/57/6dc01112bd7f28c30804661f546ece203c53d8": "82cfefeab2a7485cb725a6561e7e872b",
".git/objects/56/51b1c40f053cae2d6c3598e49384e31cbac94a": "80ec1f781c544e1c346c5a80d1e02d11",
".git/objects/54/959bf9e776c990460f2582adee80d317062d20": "42f537507af28f87ed8e8594cdcb1f6c",
".git/objects/53/c534b7fecfd84e465c8943fe3adf500a4444f4": "0a7a55aca46918b78797022826022830",
".git/objects/52/4303c4f0c20e6cd19aa1d35805e98c2c05cb7c": "580a9907e2d0c797e146c6972ecec859",
".git/objects/51/f023e0d609798e72d46bf41309e092d72ccb07": "db3042a0346069ac48aa0dbc037c8359",
".git/objects/50/b1646e94bba61b3242a680fe3023337e191123": "782517b94184150a3136e6a6cd0b3ed5",
".git/objects/df/0cffe86b5e9f154c5ef6207120d6bd43706631": "25fc98965ccc6bb1c785995e9a0eb11f",
".git/objects/df/a7b33c63104e99c649d14847fd9aeb54cb597c": "c6326f916896ed67ec8539ee8edf01d2",
".git/objects/df/0d011bcfcee38e6870732317f9aaf2df849a9d": "9729f83d18521727ee016e53c886f11e",
".git/objects/da/fd65422747502c19b5c74b4230282644d2169c": "d8a62caf99a372ff6c7692e143787ce3",
".git/objects/da/d42c5ad7dad57954fc9a051ee7e222e83bee45": "6543a78a1aca04245f0a29f4589e72c1",
".git/objects/98/2ca462b1b047c945d3b7b0123eb42dfd8d48cd": "e2be66af9809d0770cc2aaf43b685ccc",
".git/objects/98/57c9b3b0448c92818efc5fda0f206b21914168": "ecbde07c564dabbec0f249821051b8af",
".git/objects/96/1afefb66cb70ea2f10784029572e5f68ae4740": "ab3e2519887386d15edb98a6ed41ec98",
".git/objects/97/1a4f23f791f75d4e604ad717735ee55529eda5": "939a318baff8276946fbda8b34833e49",
".git/objects/91/73c13cdcae1b53a7745ba56f689c243827ed7a": "d9e7e136bd3ad247426e5630a5a06b85",
".git/objects/91/30149d78175752631602c6706e7b669c3baa77": "6fcf0c190ec8fb0a843675d63fedff39",
".git/objects/90/bcfcf0a77ab618a826db0fd8b0942963b653af": "fc109675cdf1233dd6599a4c3c0a7a69",
".git/objects/ea/4d2d97b8bc1df2abebce0d4f8c58789f723eb1": "b3916d000f74e86fcf6fc5d0d42edefa",
".git/objects/be/b4d228104cd985130e6eed7ccabdb63e94ce27": "1454b3a297304c0525924ff1014afbc6",
".git/objects/fb/3bbc19121046306f1e6c663a8f4830e1d011db": "4ecb1d74be791d69f2b2e0e5c8ded64d",
".git/objects/fb/8d298e9bb8e090139bbc5e958f11a237672825": "f55d60b27d8496680c04ba41d8033bb7",
".git/objects/bf/d3119c62d9976dde9b1e59c572c678cf5811a0": "f9dec35dcdd05dea8fd330c309ce774d",
".git/objects/af/c5e4b05ee6f4be4f17eb616742b59aee4c5ac1": "68f6a2adf55cd4dfc81988254771cd8e",
".git/objects/af/8293829c90ce63cc4c5eda0318003785ffcba1": "a42cacdb6a06df51613ac64bb8e887f0",
".git/objects/ad/2f90b78480aeb6608226d9db4ecbd3ec06aaeb": "4add97a99941aa0e9eed0f2173416ade",
".git/objects/ad/c5d618d6912cb3a67e4745b63764120f93d17f": "76c77779688a2f9fd0a1e7b54558380e",
".git/objects/ad/14662e25e7a4e3bd7f543c126ac24417bc3665": "fe1ee7323a9b7fa3eab34e43a4a095f7",
".git/objects/bc/a93b8efbb18a13e15025ad41d23db8267d2577": "f127f8ddefb6640eeee8b7bf37539633",
".git/objects/cb/29415de4f5a669c1b47e34ab889b5fdee6e428": "72a6b047fa00042be4eb409929029532",
".git/objects/ac/f23231aea22e1a95761f7eafd35f1d42ea6b84": "aa606aaf1ca5d7dc7c46a93110121032",
".git/objects/ac/9975c585ede6958758980ade161f687d40d58b": "c5b7c799a83b4c73d584bc39c3f513f7",
".git/objects/bd/ab208b69d287128195eccbd084c8cf4ca658c3": "353c0e966bc44ea73fbfd9bd7a9d47cb",
".git/objects/ba/5317db6066f0f7cfe94eec93dc654820ce848c": "9b7629bf1180798cf66df4142eb19a4e",
".git/objects/cc/fab74c1f56c330985060e2247607eaedb3c7d7": "ad5b6117df489509af208438785f208b",
".git/objects/99/4aa9ef9f50495a3ac558630b0234680be23c2f": "bae80a48dc08f6d9f1529c1c01b1e6e6",
".git/objects/bb/5785e3278ab7a24b3080cf22ea0f609aab4595": "ae1dd5f990a0669296173759207a0221",
".git/objects/ff/fe72b186ac075f6b0c20cb6a339ac2ecd94112": "93c80de2570a2fff7cc6a76c04e26f85",
".git/objects/aa/80f9dd92e6c7f3669dd8405ae7c6769e74aea3": "62ce793850c67e2b9a47604115e00b2a",
".git/objects/fd/4e66e81f3507b190fb2986a26a45c1c380e302": "57cb2af221a818bee8e544755bfe7c37",
".git/objects/fd/ec9906621904180f42bd5c91f377397fd6cf95": "2c032e9a251c82d797dcda79436fdca5",
".git/objects/ce/9c30a98541e23244876fef9dc67c2639fdd746": "98a5597ebadc7b337314bff0d146261b",
".git/objects/ce/0013167f852a873b639e301088c094d468a750": "abcbb34d5d2aa134d2f99915ce0985c5",
".git/objects/ce/f1a9985191f53c4a8a35811d1caeecdd1a1820": "066cfc503f7dfc5da740bd9274321373",
".git/objects/b6/55dbcfb123ed06c7eeb87dfc96ecf6759363dd": "d93c3e648f119e4c4432721825f708e1",
".git/objects/f3/371c0cbd14c89a7d2b5a72e4e4f9cdc6d6017e": "3cec692054e902e6efc1520492f5359b",
".git/objects/f3/a82b3a48b6d6380598a4763cc016e011d39e4a": "c0349c28b9b4500984003c44a199772b",
".git/objects/f3/c9113fcf0b02e1deea8246bfd27408becc8401": "e1a9b83910132fc26ae3f621bf46419e",
".git/objects/f3/b5fa1b21fe0c344159760cc587294587a023f1": "e7092e6d4c229ef715547c90fde3c102",
".git/objects/b7/7fb0705c28d647d0bf7b25246af566a791b2ec": "3e62da48353cb59312f01748fbb1c1fb",
".git/objects/b7/8ce017aec53432d1dce1ecbbbd66616d58227d": "25400bfbf0b45473cd6b2ac4b67dd0a3",
".git/objects/a8/3a677c56df6f1ac395d2ba71e60a08b0985e97": "abe5b4b1bd9b8a69c6ea184f6e3f90a8",
".git/objects/a8/d4240e6adb3ac1db859085b769a0715be03c72": "13ce0886d58a423300953fcf77c12cc6",
".git/objects/c1/48f67f5e9fe4a108519eeaace89e708a51f8f5": "6bc70a9837e5c042408be9e2646cf0e4",
".git/objects/f2/04823a42f2d890f945f70d88b8e2d921c6ae26": "6b47f314ffc35cf6a1ced3208ecc857d",
".git/objects/a7/d69db5e32646c3fecf51bd03dc1a61c8189fae": "6dde38526369fb1ce4460802c7ca0c94",
".git/objects/e3/9908b9844939a3c6d6baccced5771b8c1b1b2d": "a88d3cae2aec9cb4a6812cc5929e20eb",
".git/objects/c2/d77462d298cdb261f5e2eed5218fcba35cbe4e": "9c45ee9ff72a9158e4081b4cfcd6dc64",
".git/objects/e0/6f361eb6d429290806b9f9cd7a0aebce22be4d": "1f63dcb91631625f83d72f5e7ec45427",
".git/objects/f1/ed8538287499647d923d7d8f517a00cdac4e3a": "025ba8d62c7a02b69dea1a1c11f44d82",
".git/objects/b5/788016781af3a5662a9278b57097d352b56ee7": "d616da4010101cd8477160439928acab",
".git/objects/b5/b94852a57b19bcb357a6cae2cae2e7910e05a1": "2d8fa1fdae6fcfc2d0752e2e1a0cec59",
".git/objects/a4/5c65f008e7d6ff34edaf53af15ea471d4f6d90": "2ca2775b9530ea66ab9790d3e79535c2",
".git/objects/e1/a988dc9e80be9a0803e22d021b1e81fdcc5b94": "59651b311a9f69d43ce4376d4350a6bc",
".git/objects/f0/9aec6318dbec88491e3e488526882eaa930f37": "df191431173dbb0f05c74b7f146cac29",
".git/objects/f0/e94ec196757e8660b567d8ece7f99869927913": "2f6e34aa5ec9053d1b002f4be5c2aa6a",
".git/objects/f0/dbd14f3795a40b23cbe5b826f776f4ea7cba4c": "08ab3d89a8362063aee765a77a164316",
".git/objects/c3/1b6ab62a57edd79441ca939bb7e18fc1b09c63": "2b44eea911c5addfd4466b09b1cf89ff",
".git/objects/c3/29dd489197cc5495e3c7e899fcaa46bba169b7": "d9877c8360f9a1416119db1a2cd616c2",
".git/objects/a3/065e441a0e1f1a65e9109ec9bc4f826fccac24": "26426cd73e4fd33e3d33b0af6f2f7f0b",
".git/objects/e7/7d699ab6a1bfd1e3eab6db428222e108342aec": "1ff4847f78ba7560153ffd586b21bb18",
".git/objects/e6/9de29bb2d1d6434b8b29ae775ad8c2e48c5391": "c70c34cbeefd40e7c0149b7a0c2c64c2",
".git/objects/f8/96dcf1c7fb118fc491094edd6244e16856d586": "c7a829ad7a93c2ca6266dc49eb9c4a64",
".git/objects/f6/e50e89363483070b25106b94f729ae38587d28": "67c5eb426b38dd7812b1cdae68f12520",
".git/objects/c5/0b9ddfde9da7ebb2f67eba68d58fa2cdee902a": "eebc409e1e13b245ef55202c300d9522",
".git/objects/f7/38e218ae2b4e9c33a1833a49fe20027e869aa1": "7f4886ba7687e0ba580f005e93c9bb02",
".git/objects/f7/648cc3ff02c44e9594ccbd71deec742e253c2f": "aef97c7b4a4f58638269197105336f9a",
".git/objects/f7/8020dd4028d56497c44b7afa94985f0d18f8ce": "004a94d5f38032ad77608feb04ff9f9a",
".git/objects/a2/555a6c048de98d68f534fbba18baf4b4311e50": "9ed2bb263c343257fc6f64e7a5225b17",
".git/objects/f5/27248ad547015ad8af1181e646da3b235de08f": "20b958a6856876e2790f166ccee06a7d",
".git/objects/f5/0fc6c14e67a228c4ba9a61b1357c16410e8228": "6453ea62e511b942790ded81692131be",
".git/objects/e4/167cb51f66c60ef7d9500b450303b5da175574": "286fb1ade69316292366aa238cccce95",
".git/objects/e4/0c63ab1e5c240841f3b465ade920d60be6328f": "3704ba38d907280d299f03533348964c",
".git/objects/c8/9b3527fe57ad3b32061f36b73c756ead3fb071": "5e53143606d37f205f74fabc60e3c5a6",
".git/objects/f4/33b1a53f5b830a205fd2df78e2b34974656c7b": "251acea1c5c5dab8527f26be8d9e8682",
".git/objects/b1/ad168ad0dd09b578cafec31d2666049b4d8718": "88c395855841869f65b491a0a4c6710a",
".git/objects/b1/5ad935a6a00c2433c7fadad53602c1d0324365": "8f96f41fe1f2721c9e97d75caa004410",
".git/objects/c9/edf67cf6d640607080ad2775c14760df77dd96": "67c33e7aeb283250fbaa4c61b0f4442d",
".git/objects/9c/3169f0d9a083b462427bf4e46a25296ebbd862": "3c227d77ab9de6b03fcc837fc9736434",
".git/objects/e9/2ea5b3b99b1f20d31c9760481de0472e72685b": "f75eb6154288e11155030f50b41f4441",
".git/objects/9f/0334cac7f3852b4d06dc9e5cf0f9646ba21a5e": "9787cfbf404ea900318bc6621e432536",
".git/objects/b9/b22b67879d4043c75b617a24f96b0bd47cf4ca": "578697aa7208ab77a3251b8c584da9a9",
".git/objects/b9/5045b400a77419292cab245f9f66f6298dbb5d": "098fbf831d18bfd5b3a2b9955c6e5407",
".git/objects/a9/91f51138ffe059d588003dc7936aff059a0428": "b73a35563fa129bd884d8b5c53ee9231",
".git/description": "a0a7c3fff21f2aea3cfa1d0316dd816c",
".git/index": "5d08f52fc03c69b2331f8ecffa88dd08",
".git/hooks/applypatch-msg.sample": "ce562e08d8098926a3862fc6e7905199",
".git/hooks/prepare-commit-msg.sample": "2b5c047bdb474555e1787db32b2d2fc5",
".git/hooks/update.sample": "647ae13c682f7827c22f5fc08a03674e",
".git/hooks/push-to-checkout.sample": "c7ab00c7784efeadad3ae9b228d4b4db",
".git/hooks/pre-commit.sample": "305eadbbcd6f6d2567e033ad12aabbc4",
".git/hooks/post-update.sample": "2b7ea5cee3c49ff53d41e00785eb974c",
".git/hooks/commit-msg.sample": "579a3c1e12a1e74a98169175fb913012",
".git/hooks/pre-push.sample": "2c642152299a94e05ea26eae11993b13",
".git/hooks/pre-merge-commit.sample": "39cb268e2a85d436b9eb6f47614c3cbc",
".git/hooks/fsmonitor-watchman.sample": "ea587b0fae70333bce92257152996e70",
".git/hooks/pre-applypatch.sample": "054f9ffb8bfe04a599751cc757226dda",
".git/hooks/pre-rebase.sample": "56e45f2bcbc8226d2b4200f7c46371bf",
".git/hooks/pre-receive.sample": "2ad18ec82c20af7b5926ed9cea6aeedd",
".git/logs/HEAD": "632bcbf84b654b803312f5b61f4f1f6a",
".git/logs/refs/heads/master": "632bcbf84b654b803312f5b61f4f1f6a",
"version.json": "da2560c45c9c5150b2dfb8c4cc659173",
"pdfjs/LICENSE": "2ee41112a44fe7014dce33e26468ba93",
"pdfjs/pdf.min.js": "96de323330f8b8336f637a0051835e00",
"pdfjs/pdf.worker.min.js": "a53a71a2a5d618ed0f86ebf099db032a",
"pdfjs/cmaps/78-EUC-H.bcmap": "6d23b789047f6fa8f6923e7ae411d642",
"pdfjs/cmaps/78-EUC-V.bcmap": "5d7d0e488fb52b2a4f8d240b0d572e89",
"pdfjs/cmaps/78-H.bcmap": "1185e3229597bc4c1fb1ae6f0c7b2e13",
"pdfjs/cmaps/78-RKSJ-H.bcmap": "a3820f0a3029a225c3006b28153a518d",
"pdfjs/cmaps/78-RKSJ-V.bcmap": "5c65c928ce1d77770cff741c2f33bc11",
"pdfjs/cmaps/78-V.bcmap": "0d300f0f9e60396df0a524511c245944",
"pdfjs/cmaps/78ms-RKSJ-H.bcmap": "fe0b824fd3c0c4d56bb71fc83f5e3b00",
"pdfjs/cmaps/78ms-RKSJ-V.bcmap": "4a0fc4d9e4b243bbc1aaa24f7dc35f90",
"pdfjs/cmaps/83pv-RKSJ-H.bcmap": "94b942a274043dac7fb8c9325a944be9",
"pdfjs/cmaps/90ms-RKSJ-H.bcmap": "f004fca8008bd7c441dd3c58a390f266",
"pdfjs/cmaps/90ms-RKSJ-V.bcmap": "04d52a362bd8c27fec29dcec9728ef77",
"pdfjs/cmaps/90msp-RKSJ-H.bcmap": "155fc53b29911db7197dd92832157fbe",
"pdfjs/cmaps/90msp-RKSJ-V.bcmap": "22e09450e898241b030ce5b4d542659b",
"pdfjs/cmaps/90pv-RKSJ-H.bcmap": "87fe105691f63e1ca8fa6269a99e20c8",
"pdfjs/cmaps/90pv-RKSJ-V.bcmap": "a6bea88d2434f1daeffe7965347ad534",
"pdfjs/cmaps/Add-H.bcmap": "f6efdbb61d3d966df09cc6c298c29868",
"pdfjs/cmaps/Add-RKSJ-H.bcmap": "efcdf16f5fd9e20c90f9e393fbea3e1d",
"pdfjs/cmaps/Add-RKSJ-V.bcmap": "0caedf6b6009d36caa4a3f354856bbc8",
"pdfjs/cmaps/Add-V.bcmap": "f70574fdd480d364a32532c5af31a397",
"pdfjs/cmaps/Adobe-CNS1-0.bcmap": "175673c4e9ae968dcea3eaca4b7b7d1a",
"pdfjs/cmaps/Adobe-CNS1-1.bcmap": "1706915b9e351f7bf784e45ff0bc5d35",
"pdfjs/cmaps/Adobe-CNS1-2.bcmap": "c32fa54e54bd3a328ce0cbed30a6d09e",
"pdfjs/cmaps/Adobe-CNS1-3.bcmap": "68996101860e16ad38924a1c5a7b54d8",
"pdfjs/cmaps/Adobe-CNS1-4.bcmap": "52f19088dd3f2dc15715d4204fd68b7c",
"pdfjs/cmaps/Adobe-CNS1-5.bcmap": "6f7e75c26fd017c6070ce087170c79df",
"pdfjs/cmaps/Adobe-CNS1-6.bcmap": "50690e841492eb306a3554ec93d22727",
"pdfjs/cmaps/Adobe-CNS1-UCS2.bcmap": "6a32d36d37017a2e157b06dcc57b9eef",
"pdfjs/cmaps/Adobe-GB1-0.bcmap": "f2997b05ae8aafd00114f98b2718f712",
"pdfjs/cmaps/Adobe-GB1-1.bcmap": "8cb590d42c29a684b45cd2323d804f2e",
"pdfjs/cmaps/Adobe-GB1-2.bcmap": "4b816ff568b22bcd31417ae176c2af06",
"pdfjs/cmaps/Adobe-GB1-3.bcmap": "be5c8267c6fe28d9f4ae11221a3c8c3c",
"pdfjs/cmaps/Adobe-GB1-4.bcmap": "e21e5a23751a1bcf9a05868190506a56",
"pdfjs/cmaps/Adobe-GB1-5.bcmap": "4fe4c440c3f09425f2b114e42ecb866e",
"pdfjs/cmaps/Adobe-GB1-UCS2.bcmap": "af9f90c0950eb1a4523bcca7a679d19b",
"pdfjs/cmaps/Adobe-Japan1-0.bcmap": "a066edf925d652e4566741be7aaf2e77",
"pdfjs/cmaps/Adobe-Japan1-1.bcmap": "2296cdd2b9e96b0a95d3cb9a0f98747c",
"pdfjs/cmaps/Adobe-Japan1-2.bcmap": "a935e26eb05160ba7b3c45255b0156ee",
"pdfjs/cmaps/Adobe-Japan1-3.bcmap": "a97917c0e0f219e1cac2e471f69ba409",
"pdfjs/cmaps/Adobe-Japan1-4.bcmap": "1d1305c42d75b212dad20c6fb80d0bf1",
"pdfjs/cmaps/Adobe-Japan1-5.bcmap": "123581eb09766fcd3d1626b5e2fa2f0c",
"pdfjs/cmaps/Adobe-Japan1-6.bcmap": "1c541669cdee3ef8c2e8f29f99f4a9f8",
"pdfjs/cmaps/Adobe-Japan1-UCS2.bcmap": "35f4e7f02523120aa37c79790a1b48bb",
"pdfjs/cmaps/Adobe-Korea1-0.bcmap": "8bd552079ccb0724d40e8fb3a0724006",
"pdfjs/cmaps/Adobe-Korea1-1.bcmap": "84eb56b5caf745cabd9229f37db72db9",
"pdfjs/cmaps/Adobe-Korea1-2.bcmap": "1752dd13143dafcbd7674bdc35acdaeb",
"pdfjs/cmaps/Adobe-Korea1-UCS2.bcmap": "2b666a3cd23be13c9d2b77189345150a",
"pdfjs/cmaps/B5-H.bcmap": "683aa95fc49aa53b2982c076e1d57463",
"pdfjs/cmaps/B5-V.bcmap": "dd87b4ad5c26fad4efe5655dcd150c3c",
"pdfjs/cmaps/B5pc-H.bcmap": "ad22300d6dba5b2343e2c05d38725b5d",
"pdfjs/cmaps/B5pc-V.bcmap": "f082e890137d28d3ff1db7dd53d857df",
"pdfjs/cmaps/CNS-EUC-H.bcmap": "25edb8902ccdf5cca8393826ba76537c",
"pdfjs/cmaps/CNS-EUC-V.bcmap": "dfc3bd3ebe7c403150cabf10d66d6231",
"pdfjs/cmaps/CNS1-H.bcmap": "e2abbde56299f848291e059d041312e8",
"pdfjs/cmaps/CNS1-V.bcmap": "2793eed7c84487bd846f38f26843722c",
"pdfjs/cmaps/CNS2-H.bcmap": "6ceb8bae07c42f08b9bada4cc611caea",
"pdfjs/cmaps/CNS2-V.bcmap": "1a116f3db2e9f2d5871246c0a72d79d2",
"pdfjs/cmaps/ETHK-B5-H.bcmap": "6992841a10b5b04cd62f1ec7a2fd8bb8",
"pdfjs/cmaps/ETHK-B5-V.bcmap": "7a10542e0ff8112686846d6c50fefc7f",
"pdfjs/cmaps/ETen-B5-H.bcmap": "64f3db1a350af8c595f591b39ba96e21",
"pdfjs/cmaps/ETen-B5-V.bcmap": "20fc6bca6d21e5cad9fb2e650f9ae034",
"pdfjs/cmaps/ETenms-B5-H.bcmap": "c00836e71e8c4e521632634f03990b6c",
"pdfjs/cmaps/ETenms-B5-V.bcmap": "fd9fcb08808af325bb9d7c65b8f5332b",
"pdfjs/cmaps/EUC-H.bcmap": "a148cb650e78045565f5a93f9fdf4352",
"pdfjs/cmaps/EUC-V.bcmap": "085cdc069606e1879e9a53db7c695581",
"pdfjs/cmaps/Ext-H.bcmap": "f78457b4f98a6be2820e6bbad710474d",
"pdfjs/cmaps/Ext-RKSJ-H.bcmap": "bb6a6dfab041b3820249bb72bf23cba8",
"pdfjs/cmaps/Ext-RKSJ-V.bcmap": "4b3106c186de7ccf3b56999b6b3bf32c",
"pdfjs/cmaps/Ext-V.bcmap": "c6bf9c0e52edc7f7c9c28b4ba34bc311",
"pdfjs/cmaps/GB-EUC-H.bcmap": "1982d7870002a219da5cb6a80e418445",
"pdfjs/cmaps/GB-EUC-V.bcmap": "4489f113f6405d419c7590a59520ed2f",
"pdfjs/cmaps/GB-H.bcmap": "69530bd74ed5eb6e117f5ebbbb869664",
"pdfjs/cmaps/GB-V.bcmap": "576c153301c977f903a01e28927f721b",
"pdfjs/cmaps/GBK-EUC-H.bcmap": "546ff998ffca9e8f5171705548b73947",
"pdfjs/cmaps/GBK-EUC-V.bcmap": "e801ec722f7eabf2a3f7e3fd00d92c36",
"pdfjs/cmaps/GBK2K-H.bcmap": "ace168da92203829634b37aa60636b46",
"pdfjs/cmaps/GBK2K-V.bcmap": "3e25abf6ef781f84dc1fbe21776ca2fe",
"pdfjs/cmaps/GBKp-EUC-H.bcmap": "ae828bc249c7fc18c84c2f5c58eceb58",
"pdfjs/cmaps/GBKp-EUC-V.bcmap": "986a674beebba7ffa85c0a351f571e19",
"pdfjs/cmaps/GBT-EUC-H.bcmap": "a109d1ca6837ce5f5565c28d3b10db14",
"pdfjs/cmaps/GBT-EUC-V.bcmap": "f5ff779f0b6e6fdef747f22e8ddff800",
"pdfjs/cmaps/GBT-H.bcmap": "4e90c37287e2b90c921e4a19c57d6608",
"pdfjs/cmaps/GBT-V.bcmap": "6b7422f3be63297a537edb3f16e72b98",
"pdfjs/cmaps/GBTpc-EUC-H.bcmap": "25eeeca5113ba0b3f5e6b3801c94e7d5",
"pdfjs/cmaps/GBTpc-EUC-V.bcmap": "e8eba8d9c036830493e148720377d119",
"pdfjs/cmaps/GBpc-EUC-H.bcmap": "f5693d775aec9a96a26b2970a61d2e8e",
"pdfjs/cmaps/GBpc-EUC-V.bcmap": "b5cde365a48639163ecd3086ee0dab23",
"pdfjs/cmaps/H.bcmap": "627aeed8bfccb1ed45805efc48dd4ce0",
"pdfjs/cmaps/HKdla-B5-H.bcmap": "c31304dbfa1fe8990e5ea68676a0df95",
"pdfjs/cmaps/HKdla-B5-V.bcmap": "09e2c1b09885843ac57479d72402145a",
"pdfjs/cmaps/HKdlb-B5-H.bcmap": "3e1ec904aae270a8be1b6fd4c96326eb",
"pdfjs/cmaps/HKdlb-B5-V.bcmap": "92dc4bf1a4567215adab3d797654ad46",
"pdfjs/cmaps/HKgccs-B5-H.bcmap": "9261c86d4041514d3a635b7d594d6abc",
"pdfjs/cmaps/HKgccs-B5-V.bcmap": "f132983d5f5420286682b172658a2ec1",
"pdfjs/cmaps/HKm314-B5-H.bcmap": "6cef006196f7b8f5fc8900f3b5401381",
"pdfjs/cmaps/HKm314-B5-V.bcmap": "4286ece506e56645b39ba68db5a07083",
"pdfjs/cmaps/HKm471-B5-H.bcmap": "1aae686eacbdb6060b539fc0c707d8cf",
"pdfjs/cmaps/HKm471-B5-V.bcmap": "cc4d2cb9929ed45e16bf61c0abc7479f",
"pdfjs/cmaps/HKscs-B5-H.bcmap": "1bd13e99b26e216ecb42b311df49e6af",
"pdfjs/cmaps/HKscs-B5-V.bcmap": "2806aabef1c7dc9b36ef8182ceaab582",
"pdfjs/cmaps/Hankaku.bcmap": "417dcb6fd94965007413db517d3fd067",
"pdfjs/cmaps/Hiragana.bcmap": "649cb471527a4da81e6d07664c035477",
"pdfjs/cmaps/KSC-EUC-H.bcmap": "28a11b2394ffab355c68bf51629fa95c",
"pdfjs/cmaps/KSC-EUC-V.bcmap": "61f1b5baf1ce16facee14cf148554e10",
"pdfjs/cmaps/KSC-H.bcmap": "858801396e7064112f546954633f1a61",
"pdfjs/cmaps/KSC-Johab-H.bcmap": "45d61007e3761bb08e3479971b7cea94",
"pdfjs/cmaps/KSC-Johab-V.bcmap": "7c054594c09a5ac87361e486afe689bf",
"pdfjs/cmaps/KSC-V.bcmap": "b4ce24d7d1f815927c5559e983b86ffd",
"pdfjs/cmaps/KSCms-UHC-H.bcmap": "573d3648c7706e998b055e6af116cf72",
"pdfjs/cmaps/KSCms-UHC-HW-H.bcmap": "d2890889e32e6582435b33aae2ff4e2a",
"pdfjs/cmaps/KSCms-UHC-HW-V.bcmap": "32424d5d84512218ea0812fe6db587c6",
"pdfjs/cmaps/KSCms-UHC-V.bcmap": "8a7816d2df1da6d26e916b7c90cdc59c",
"pdfjs/cmaps/KSCpc-EUC-H.bcmap": "6beae596a780f2e4a4de74b5ed9999e1",
"pdfjs/cmaps/KSCpc-EUC-V.bcmap": "65e5a7c51efeb1a7d286edd3bc9e6e26",
"pdfjs/cmaps/Katakana.bcmap": "28405011de4a74f5e78e02bccb85eaf6",
"pdfjs/cmaps/LICENSE": "18b1bb59e2bec1a9142d820c8f2b3a69",
"pdfjs/cmaps/NWP-H.bcmap": "b7cce8e1696a0f3f18f5fea7201ffd87",
"pdfjs/cmaps/NWP-V.bcmap": "562550c483c23aeefcdb3e8e1e5eadb8",
"pdfjs/cmaps/RKSJ-H.bcmap": "8bcf3f8777b3a7e8dc52fa3a921cea13",
"pdfjs/cmaps/RKSJ-V.bcmap": "4bda602f6d2cdd94ba08c2f9c388e582",
"pdfjs/cmaps/Roman.bcmap": "ccd95559d60a9d72d3a50039e83f6b54",
"pdfjs/cmaps/UniCNS-UCS2-H.bcmap": "94e0d8eda9e3cfcd6447ba6be938286a",
"pdfjs/cmaps/UniCNS-UCS2-V.bcmap": "2e01733017a16eddd9ab837f8ca275e4",
"pdfjs/cmaps/UniCNS-UTF16-H.bcmap": "8243da01521d95e9cbbf0a9581cb9b8a",
"pdfjs/cmaps/UniCNS-UTF16-V.bcmap": "273d10d22bfd890d0c7a4a1c0fac3d0c",
"pdfjs/cmaps/UniCNS-UTF32-H.bcmap": "ffd5764a6de25e35c218633a153aee60",
"pdfjs/cmaps/UniCNS-UTF32-V.bcmap": "2db93aee01ee80ec4f91dce93f48501a",
"pdfjs/cmaps/UniCNS-UTF8-H.bcmap": "edcae260fcd8ae26bd68c787c3a9fb19",
"pdfjs/cmaps/UniCNS-UTF8-V.bcmap": "380c81f19a765fa3577e9b9c030c90a0",
"pdfjs/cmaps/UniGB-UCS2-H.bcmap": "f19fb20d2b1cb681ef320816e6064b28",
"pdfjs/cmaps/UniGB-UCS2-V.bcmap": "e612b97dc2bf7592a35941a01f2c0fb2",
"pdfjs/cmaps/UniGB-UTF16-H.bcmap": "197ead1238cf310794bf8c440c6c951e",
"pdfjs/cmaps/UniGB-UTF16-V.bcmap": "816ee62d950547ef64157ffc9c8eb7a1",
"pdfjs/cmaps/UniGB-UTF32-H.bcmap": "7e80b8251c61612c682fc1722caa8fed",
"pdfjs/cmaps/UniGB-UTF32-V.bcmap": "d1716f8249d50ce2c0483c56e8905e85",
"pdfjs/cmaps/UniGB-UTF8-H.bcmap": "efe5b01ff58a88047f2927a06c44d8af",
"pdfjs/cmaps/UniGB-UTF8-V.bcmap": "c488f7851343b8c193fa7d60ee961272",
"pdfjs/cmaps/UniJIS-UCS2-H.bcmap": "d3c57acf7d97190d2f44607c35cf8985",
"pdfjs/cmaps/UniJIS-UCS2-HW-H.bcmap": "88d9668d4e0fe2cca6a05126eda0ff33",
"pdfjs/cmaps/UniJIS-UCS2-HW-V.bcmap": "86ac1bd54fadca24ad7b1e819e3be5c9",
"pdfjs/cmaps/UniJIS-UCS2-V.bcmap": "54bac7377fcb902bec305b2589a742b9",
"pdfjs/cmaps/UniJIS-UTF16-H.bcmap": "84f5a941b57142fe3f1941442b0e5be6",
"pdfjs/cmaps/UniJIS-UTF16-V.bcmap": "db6a81ba21b84fa2a59faac42b323242",
"pdfjs/cmaps/UniJIS-UTF32-H.bcmap": "09e701c16b91705c4a74e54f9b5548e4",
"pdfjs/cmaps/UniJIS-UTF32-V.bcmap": "b5d631a40f709e3747220de2641b4e39",
"pdfjs/cmaps/UniJIS-UTF8-H.bcmap": "48bfd003325873efab276db8a1ae34b9",
"pdfjs/cmaps/UniJIS-UTF8-V.bcmap": "029c1bbcf404512f1a7fe5d48833d41d",
"pdfjs/cmaps/UniJIS2004-UTF16-H.bcmap": "1f037331a2bf13ecac7b25e749d77b61",
"pdfjs/cmaps/UniJIS2004-UTF16-V.bcmap": "cd2354135bdca01b516f0ab5d23198dd",
"pdfjs/cmaps/UniJIS2004-UTF32-H.bcmap": "d8fe0443a0412540621c8717030cea0a",
"pdfjs/cmaps/UniJIS2004-UTF32-V.bcmap": "bae31bac63e6b5d498116be513776f4b",
"pdfjs/cmaps/UniJIS2004-UTF8-H.bcmap": "ce0f823592f53616c7ae6544ceec099b",
"pdfjs/cmaps/UniJIS2004-UTF8-V.bcmap": "8920d15338280d50b89404dc6209e3c4",
"pdfjs/cmaps/UniJISPro-UCS2-HW-V.bcmap": "982413ac0838783f38bdffc16dae96e5",
"pdfjs/cmaps/UniJISPro-UCS2-V.bcmap": "b3a9a06f3284bc0b5b653998c57dd2c7",
"pdfjs/cmaps/UniJISPro-UTF8-V.bcmap": "870c2e8dbbce67547c940cc04d9aea76",
"pdfjs/cmaps/UniJISX0213-UTF32-H.bcmap": "1af0093c3e866566e599f4122ffd3738",
"pdfjs/cmaps/UniJISX0213-UTF32-V.bcmap": "c7b74503909b3143712fa48df5bac8dd",
"pdfjs/cmaps/UniJISX02132004-UTF32-H.bcmap": "78f91a094e3ba73570a907f26e5dfb6b",
"pdfjs/cmaps/UniJISX02132004-UTF32-V.bcmap": "34a245178a071696fa87285a14a6a572",
"pdfjs/cmaps/UniKS-UCS2-H.bcmap": "1bccd691db023fbebc2300c5053075f2",
"pdfjs/cmaps/UniKS-UCS2-V.bcmap": "b5f48b86ad0a973ab4363d76dd02c82f",
"pdfjs/cmaps/UniKS-UTF16-H.bcmap": "f3f4d4d463821193c6989f2b65c20863",
"pdfjs/cmaps/UniKS-UTF16-V.bcmap": "0d45980df8769bd3b1b14687206d0c63",
"pdfjs/cmaps/UniKS-UTF32-H.bcmap": "0c33937aceaa1b85e4aad18b3906b906",
"pdfjs/cmaps/UniKS-UTF32-V.bcmap": "534254835ba655f6e61b36796c73f1a8",
"pdfjs/cmaps/UniKS-UTF8-H.bcmap": "23efe636bda29ae5c4fcbc710b970e0a",
"pdfjs/cmaps/UniKS-UTF8-V.bcmap": "f7b676cfe90f97ea650baf780b4886f9",
"pdfjs/cmaps/V.bcmap": "fe6a499319094136b2aa5b7edc627117",
"pdfjs/cmaps/WP-Symbol.bcmap": "b24c3ddd810f5a50a671731381c3faf5",
"flutter_bootstrap.js": "fd2921e2793d6eb1ca7f63310d0d6ade",
"assets/NOTICES": "9bddc48a5b046fc2fa6c8dd5933caadc",
"assets/packages/wakelock_plus/assets/no_sleep.js": "7748a45cd593f33280669b29c2c8919a",
"assets/packages/cupertino_icons/assets/CupertinoIcons.ttf": "e986ebe42ef785b27164c36a9abc7818",
"assets/FontManifest.json": "19d82666afc0a7a5d1ba02ed9da80b4b",
"assets/shaders/ink_sparkle.frag": "ecc85a2e95f5e9f53123dcaf8cb9b6ce",
"assets/fonts/MaterialIcons-Regular.otf": "039153af591968c20d2d47aaf707bf4d",
"assets/AssetManifest.json": "72b06eeaef03e5826b775d22cac8502b",
"assets/assets/icon/icon.png": "a8a59d80b1023023f67b71a414dafdb4",
"assets/assets/icon/icon.svg": "bc8e3ad336b25c433371d97e5f7f1469",
"assets/assets/fonts/NotoKufiArabic-Bold.ttf": "ab1c67de18ced9a6aa6161c8dddfcff5",
"assets/assets/fonts/NotoKufiArabic-Regular.ttf": "270627021677e09b2b935e40f6061c02",
"assets/assets/fonts/NotoNaskhArabic-Regular.ttf": "d1bac535bc92b84e1b0fdefaf95d88ea",
"assets/assets/fonts/NotoNaskhArabic-Bold.ttf": "8350120e29844edd6bd6a842fda55754",
"assets/AssetManifest.bin": "d050eb9e5ec2055e9c6040f50e25be1c",
"assets/AssetManifest.bin.json": "663a99cf884542cae7499190de4afe85",
"index.html": "4c38fa17e3284af93fd7dacf0d25051f",
"/": "4c38fa17e3284af93fd7dacf0d25051f",
"manifest.json": "d8e7eebad18cb5210a9002c67495990b",
"main.dart.js": "5cfdad1b25846d94a2b124b844ad149f",
"icons/Icon-192.png": "90b19f3244fe2f9e629295d2aaf8e736",
"icons/Icon-maskable-512.png": "af78ba9f0a84871c25e4f271c80f2ed8",
"icons/Icon-maskable-192.png": "90b19f3244fe2f9e629295d2aaf8e736",
"icons/Icon-512.png": "af78ba9f0a84871c25e4f271c80f2ed8",
"flutter.js": "f393d3c16b631f36852323de8e583132"};
// The application shell files that are downloaded before a service worker can
// start.
const CORE = ["main.dart.js",
"index.html",
"flutter_bootstrap.js",
"assets/AssetManifest.bin.json",
"assets/FontManifest.json"];

// During install, the TEMP cache is populated with the application shell files.
self.addEventListener("install", (event) => {
  self.skipWaiting();
  return event.waitUntil(
    caches.open(TEMP).then((cache) => {
      return cache.addAll(
        CORE.map((value) => new Request(value, {'cache': 'reload'})));
    })
  );
});
// During activate, the cache is populated with the temp files downloaded in
// install. If this service worker is upgrading from one with a saved
// MANIFEST, then use this to retain unchanged resource files.
self.addEventListener("activate", function(event) {
  return event.waitUntil(async function() {
    try {
      var contentCache = await caches.open(CACHE_NAME);
      var tempCache = await caches.open(TEMP);
      var manifestCache = await caches.open(MANIFEST);
      var manifest = await manifestCache.match('manifest');
      // When there is no prior manifest, clear the entire cache.
      if (!manifest) {
        await caches.delete(CACHE_NAME);
        contentCache = await caches.open(CACHE_NAME);
        for (var request of await tempCache.keys()) {
          var response = await tempCache.match(request);
          await contentCache.put(request, response);
        }
        await caches.delete(TEMP);
        // Save the manifest to make future upgrades efficient.
        await manifestCache.put('manifest', new Response(JSON.stringify(RESOURCES)));
        // Claim client to enable caching on first launch
        self.clients.claim();
        return;
      }
      var oldManifest = await manifest.json();
      var origin = self.location.origin;
      for (var request of await contentCache.keys()) {
        var key = request.url.substring(origin.length + 1);
        if (key == "") {
          key = "/";
        }
        // If a resource from the old manifest is not in the new cache, or if
        // the MD5 sum has changed, delete it. Otherwise the resource is left
        // in the cache and can be reused by the new service worker.
        if (!RESOURCES[key] || RESOURCES[key] != oldManifest[key]) {
          await contentCache.delete(request);
        }
      }
      // Populate the cache with the app shell TEMP files, potentially overwriting
      // cache files preserved above.
      for (var request of await tempCache.keys()) {
        var response = await tempCache.match(request);
        await contentCache.put(request, response);
      }
      await caches.delete(TEMP);
      // Save the manifest to make future upgrades efficient.
      await manifestCache.put('manifest', new Response(JSON.stringify(RESOURCES)));
      // Claim client to enable caching on first launch
      self.clients.claim();
      return;
    } catch (err) {
      // On an unhandled exception the state of the cache cannot be guaranteed.
      console.error('Failed to upgrade service worker: ' + err);
      await caches.delete(CACHE_NAME);
      await caches.delete(TEMP);
      await caches.delete(MANIFEST);
    }
  }());
});
// The fetch handler redirects requests for RESOURCE files to the service
// worker cache.
self.addEventListener("fetch", (event) => {
  if (event.request.method !== 'GET') {
    return;
  }
  var origin = self.location.origin;
  var key = event.request.url.substring(origin.length + 1);
  // Redirect URLs to the index.html
  if (key.indexOf('?v=') != -1) {
    key = key.split('?v=')[0];
  }
  if (event.request.url == origin || event.request.url.startsWith(origin + '/#') || key == '') {
    key = '/';
  }
  // If the URL is not the RESOURCE list then return to signal that the
  // browser should take over.
  if (!RESOURCES[key]) {
    return;
  }
  // If the URL is the index.html, perform an online-first request.
  if (key == '/') {
    return onlineFirst(event);
  }
  event.respondWith(caches.open(CACHE_NAME)
    .then((cache) =>  {
      return cache.match(event.request).then((response) => {
        // Either respond with the cached resource, or perform a fetch and
        // lazily populate the cache only if the resource was successfully fetched.
        return response || fetch(event.request).then((response) => {
          if (response && Boolean(response.ok)) {
            cache.put(event.request, response.clone());
          }
          return response;
        });
      })
    })
  );
});
self.addEventListener('message', (event) => {
  // SkipWaiting can be used to immediately activate a waiting service worker.
  // This will also require a page refresh triggered by the main worker.
  if (event.data === 'skipWaiting') {
    self.skipWaiting();
    return;
  }
  if (event.data === 'downloadOffline') {
    downloadOffline();
    return;
  }
});
// Download offline will check the RESOURCES for all files not in the cache
// and populate them.
async function downloadOffline() {
  var resources = [];
  var contentCache = await caches.open(CACHE_NAME);
  var currentContent = {};
  for (var request of await contentCache.keys()) {
    var key = request.url.substring(origin.length + 1);
    if (key == "") {
      key = "/";
    }
    currentContent[key] = true;
  }
  for (var resourceKey of Object.keys(RESOURCES)) {
    if (!currentContent[resourceKey]) {
      resources.push(resourceKey);
    }
  }
  return contentCache.addAll(resources);
}
// Attempt to download the resource online before falling back to
// the offline cache.
function onlineFirst(event) {
  return event.respondWith(
    fetch(event.request).then((response) => {
      return caches.open(CACHE_NAME).then((cache) => {
        cache.put(event.request, response.clone());
        return response;
      });
    }).catch((error) => {
      return caches.open(CACHE_NAME).then((cache) => {
        return cache.match(event.request).then((response) => {
          if (response != null) {
            return response;
          }
          throw error;
        });
      });
    })
  );
}
