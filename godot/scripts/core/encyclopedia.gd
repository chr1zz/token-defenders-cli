class_name Encyclopedia
## Nachschlagewerk: alles, was es im Spiel gibt, mit Bild, Namen, Text und Werten, in den Abschnitten der Infoseite
## (SECTIONS). Dieselben Einträge zeigen die Enzyklopädie im Spiel (EncyclopediaPanel, im Titelbild und in der Pause)
## und die Infoseite: godot/tools/seite_export.gd schreibt sie nach build/seite_daten.json und die Bilder daneben,
## tools/unterseiten.py baut daraus /encyclopedia/. Texte aus den Spieldaten gehen durch Lang.t; was es nur hier gibt
## (was Finance Bros und Bosse besonders macht, die Fundstücke), steht in allen Sprachen in den Konstanten.

## Abschnitte in der Reihenfolge der Seite (Schlüssel in collect)
const SECTIONS := ["heroes", "weapons", "evolutions", "fusions", "passives", "sets", "enemies", "bosses", "maps",
	"pickups", "interns"]
## Die Finance Bros in der Reihenfolge der Seite; Bosse stehen in BOSSES, der Snackautomat bei den Fundstücken
const ENEMY_KINDS := [EnemyTypes.JUNIOR, EnemyTypes.BRO, EnemyTypes.KRYPTO, EnemyTypes.BERATER, EnemyTypes.BANKER,
	EnemyTypes.PE, EnemyTypes.TRAINEE, EnemyTypes.MINI, EnemyTypes.HEDGE, EnemyTypes.ORCHESTRATOR, EnemyTypes.SUBAGENT, EnemyTypes.SAAS,
	EnemyTypes.MINER, EnemyTypes.NFT_BRO, EnemyTypes.ADVISER, EnemyTypes.STROHMANN, EnemyTypes.JETSKI, EnemyTypes.AVATAR,
	EnemyTypes.INFLUENCER, EnemyTypes.DAYTRADER, EnemyTypes.ALGO_BOT, EnemyTypes.AGENT, EnemyTypes.SABOTEUR]
## Bosse und wann sie kommen (wie Spawner.EVENTS); was sie besonders macht, steht in bosses.gd. Die Endbosse
## kommen je Model (map), auf Ebene 1 um 16 Uhr mit dem Ereignis „finale“, ab Ebene 2 um 17 Uhr als Pflichttermin
## („duty“, kein Eintrag in Spawner.EVENTS).
const BOSSES := [
	{"kind": EnemyTypes.TWIN_BLUE, "more": [EnemyTypes.TWIN_RED], "twins": true, "event": "twins",
		"de": "Kommen zu zweit. Beieinander halten sie doppelt so viel aus und heilen sich gegenseitig, also trennen: Der blaue ist schnell, der rote langsam.",
		"en": "Arrive as a pair. Close together they take twice as much and heal each other, so split them up: the blue one is fast, the red one slow.",
		"es": "Llegan en pareja. Juntos aguantan el doble y se curan entre sí, así que sepáralos: el azul es rápido, el rojo lento.",
		"zh": "成对出现。凑在一起时承伤翻倍，还会互相治疗，所以要把它们分开：蓝色的快，红色的慢。",
		"pt": "Chegam em dupla. Juntos, aguentam o dobro e curam um ao outro, então separe os dois: o azul é rápido, o vermelho é lento.",
		"ja": "2体1組で登場。近くにいると耐久力が2倍になり、互いに回復し合うので引き離しましょう。青は速く、赤は遅い。"},
	{"kind": EnemyTypes.GIER, "event": "eater",
		"de": "Frisst eure Tokens, wird dabei dicker und zieht nach einer Weile mit allem weiter, was er gefressen hat.",
		"en": "Eats your tokens, gets fatter doing it and moves on after a while with everything he ate.",
		"es": "Se come vuestros tokens, engorda y al cabo de un rato se marcha con todo lo que se ha comido.",
		"zh": "吞掉你们的 Token，越吃越胖，过一阵子就带着吃下的所有东西走人。",
		"pt": "Come os tokens de vocês, engorda com isso e, depois de um tempo, vai embora com tudo o que comeu.",
		"ja": "トークンを食べて太っていき、しばらくすると食べたものをすべて抱えて立ち去ります。"},
	{"kind": EnemyTypes.CFO, "event": "boss",
		"de": "Setzt den Rotstift an: viel Leben, harte Treffer, und er lässt sich nicht wegschubsen.",
		"en": "Takes out the red pen: lots of health, hard hits, and he can't be pushed back.",
		"es": "Saca el bolígrafo rojo: mucha vida, golpes duros y no se deja empujar.",
		"zh": "拿出红笔：血量厚，攻击重，还推不动。",
		"pt": "Passa a caneta vermelha: muita vida, golpes pesados, e ninguém consegue empurrá-lo.",
		"ja": "赤ペンを入れてきます。HPが多く、攻撃が重く、押し返しも効きません。"},
	{"kind": EnemyTypes.CEO, "event": "parachute",
		"de": "Springt bei halbem Leben am goldenen Fallschirm ab. Hinterher, sonst ist die Abfindung weg.",
		"en": "Bails out on a golden parachute at half health. Chase him, or the severance is gone.",
		"es": "Salta en su paracaídas dorado cuando le queda la mitad de la vida. Tras él, o te quedas sin la indemnización.",
		"zh": "血量降到一半时，会靠金色降落伞跳伞跑路。追上去，不然遣散费就没了。",
		"pt": "Com metade da vida, salta de paraquedas dourado. Vá atrás dele, senão a rescisão já era.",
		"ja": "HPが半分になると、ゴールデンパラシュートで脱出します。追いかけないと退職金が消えます。"},
	{"kind": EnemyTypes.LOCUST, "event": "finale", "map": "buero",
		"de": "Springt auf die Figur, Druckwelle bei der Landung, frisst Tokens und Snackautomaten und spuckt Heuschrecken-Analysten.",
		"en": "Jumps at the character, shockwave on landing, eats tokens and vending machines and spits out locust analysts.",
		"es": "Salta sobre el personaje, onda expansiva al aterrizar, se come tokens y máquinas expendedoras y escupe analistas langosta.",
		"zh": "扑向角色，落地时产生冲击波，吞掉 Token 和零食贩卖机，还会吐出蝗虫分析师。",
		"pt": "Pula em cima do personagem, solta uma onda de choque ao aterrissar, come tokens e máquinas de lanches e cospe Analistas Gafanhoto.",
		"ja": "キャラクターに飛びかかり、着地で衝撃波。トークンと自販機を食べ、ハゲタカアナリストを吐き出します。"},
	{"kind": EnemyTypes.OUTSOURCER, "event": "finale", "map": "rechenzentrum",
		"de": "Verlagert sich alle paar Sekunden dorthin, wo die Figur gleich ist (das Ziel leuchtet vorher türkis am Boden, also ausweichen), ruft ein Offshore-Team aus externen Beratern und schaltet Bereiche stromlos: Dort laufen die Waffen mit halbem Takt, und Tokens kommen nur noch aus nächster Nähe. Raus aus dem Kreis!",
		"en": "Every few seconds he relocates to where the character is about to be (the target glows teal on the floor first, so step aside), calls in an offshore team of external consultants and cuts the power to whole areas: inside, weapons run at half speed and tokens only come from right next to you. Get out of the circle!",
		"es": "Cada pocos segundos se reubica donde el personaje estará en un momento (el destino brilla antes en turquesa en el suelo, así que apártate), llama a un equipo offshore de consultores externos y corta la luz de zonas enteras: dentro, las armas van a medio ritmo y los tokens solo llegan desde muy cerca. ¡Sal del círculo!",
		"zh": "每隔几秒就转移到角色马上要去的位置（目标点会先在地面亮起青色，快躲开），召来由外部顾问组成的离岸团队，还会让整片区域断电：区域内武器只有半速，Token 只有紧贴身边才会被吸过来。离开圆圈！",
		"pt": "A cada poucos segundos, ele se realoca para onde o personagem está prestes a ir (o alvo brilha turquesa no chão antes, então desvie), chama uma equipe offshore de consultores externos e corta a energia de áreas inteiras: lá dentro, as armas disparam na metade do ritmo e os tokens só vêm de pertinho. Saia do círculo!",
		"ja": "数秒ごとに、キャラクターがこれから向かう場所へ移転します（移転先は先に床がターコイズに光るので、よけましょう）。外部コンサルのオフショアチームを呼び、エリアの電源を落とします。そこでは武器が半分の速さでしか動かず、トークンもすぐ近くのものしか集まりません。円から出ろ！"},
	{"kind": EnemyTypes.LIQUIDATOR, "event": "finale", "map": "fabrik",
		"de": "Wirft Restposten-Kisten, die nach der Landung platzen (der Kreis zeigt, wo), und macht regelmäßig das Licht ganz aus. Vorher flackert es, im Dunkeln leuchten nur die Kisten und seine Augen, danach gibt es kurz Flutlicht.",
		"en": "Throws clearance crates that burst after landing (the circle shows where) and keeps switching the lights off completely. It flickers first; in the dark only the crates and his eyes glow, then there's a moment of floodlight.",
		"es": "Lanza cajas de restos de stock que estallan al aterrizar (el círculo indica dónde) y apaga la luz del todo con regularidad. Antes parpadea; en la oscuridad solo brillan las cajas y sus ojos, y luego hay un momento de luz de foco.",
		"zh": "投掷落地后爆开的清仓箱（圆圈标出位置），还会定期把灯全部关掉。关灯前会先闪烁；黑暗中只有箱子和他的眼睛发光，之后会有一小段泛光灯时间。",
		"pt": "Arremessa caixas de saldão que estouram depois de cair (o círculo mostra onde) e, de tempos em tempos, apaga a luz de vez. Antes, ela pisca; no escuro, só as caixas e os olhos dele brilham, e depois vem um instante de holofote.",
		"ja": "在庫処分の箱を投げ、箱は着地後に破裂します（円が落下地点）。定期的に照明を完全に消します。消える前に明滅し、暗闇では箱と彼の目だけが光り、その後しばらく投光照明が点きます。"},
	{"kind": EnemyTypes.BOARD_CHAIR, "more": [EnemyTypes.BOARD_LEFT, EnemyTypes.BOARD_RIGHT], "event": "finale", "map": "zentrale",
		"de": "Drei Köpfe, die zusammen fallen müssen: Wer allein fällt, ist nur abgewählt und kommt nach der Nachwahl mit halbem Leben zurück. Dazu der Investitionsstopp: Er legt angekündigt die stärkste Waffe ein paar Sekunden still.",
		"en": "Three heads that have to go down together: a head that falls alone is merely voted out and returns at half health after the by-election. Plus the investment freeze: announced first, it shuts down your strongest weapon for a few seconds.",
		"es": "Tres cabezas que tienen que caer a la vez: la que cae sola solo queda destituida y vuelve con la mitad de vida tras la nueva votación. Además, la congelación de inversiones: avisada antes, apaga unos segundos tu arma más fuerte.",
		"zh": "三个头必须一起倒下：单独倒下的只是被罢免，补选之后会带着一半血量回来。另外还有投资冻结：事先预告，让你最强的武器停摆几秒。",
		"pt": "Três cabeças que precisam cair juntas: a que cai sozinha é só destituída e volta com metade da vida depois da nova eleição. E ainda tem o congelamento de investimentos: com aviso prévio, ele paralisa sua arma mais forte por alguns segundos.",
		"ja": "3つの頭は同時に倒す必要があります。1つだけ倒れても解任されただけで、補欠選挙のあとHP半分で戻ってきます。さらに投資凍結：予告のあと、いちばん強い武器を数秒間止めます。"},
	{"kind": EnemyTypes.HYPERSCALER, "more": [EnemyTypes.REPLICA, EnemyTypes.ANCHOR], "event": "duty", "map": "campus",
		"de": "Der Pflichttermin auf dem Cloud-Campus: riesig, im Anzug, mit Wolke statt Beinen. Kommt um 17 Uhr, und Feierabend ist erst, wenn er fällt. Er migriert im Sprint über die Karte (die Bahn steht vorher am Boden, wo er landet, bleibt eine Datenwolke) und hängt dich per Vendor Lock-in an einen Anker: Triff ihn, dann bist du frei. Ab zwei Dritteln skaliert er mit Replikaten, die kaum Schaden nehmen; nur die Instanz mit der Krone zählt, und die Krone springt. Wer seine Region verlässt, zahlt Egress. Ab einem Drittel fällt ein Viertel um ihn aus und dreht sich weiter. Wer kündigen will, hört: Die Kündigungsfrist beträgt … unbegrenzt.",
		"en": "The mandatory meeting on the Cloud Campus: huge, in a suit, with a cloud instead of legs. Arrives at 5 PM, and quitting time only comes once he falls. He sprints across the map to migrate (his lane shows on the floor first, and a data cloud stays where he lands) and ties you to an anchor with vendor lock-in: hit it to break free. At two thirds he scales out with replicas that barely take damage; only the instance with the crown counts, and the crown jumps. Leave his region and you pay egress. At one third a quarter around him goes down and keeps turning. Anyone trying to cancel hears: the notice period is … unlimited.",
		"es": "La reunión obligatoria en el Campus Cloud: enorme, con traje y una nube en lugar de piernas. Llega a las 17:00, y la hora de salida solo llega cuando cae. Migra a toda velocidad por el mapa (su trayectoria aparece antes en el suelo; donde aterriza queda una nube de datos) y te ata a un ancla con vendor lock-in: golpéala y quedarás libre. Con dos tercios escala con réplicas que apenas reciben daño; solo cuenta la instancia con la corona, y la corona salta. Si sales de su región, pagas egress. Con un tercio cae un cuarto a su alrededor y sigue girando. A quien quiera cancelar le dicen: el plazo de preaviso es… ilimitado.",
		"zh": "云园区的强制会议：体型巨大，穿着西装，腿是一朵云。17 点出现，他倒下之前不能下班。他以迁移冲刺横扫地图（路线会先显示在地面上，落点会留下一团数据云），并用厂商锁定把你拴在锚点上：打中锚点就能挣脱。三分之二血量时，他会用副本扩容，副本几乎不受伤害；只有戴王冠的实例才算数，而王冠会跳来跳去。离开他的区域要付出口流量费。三分之一血量时，他周围四分之一的区域会宕机并继续旋转。想退订的人会听到：通知期为……无限期。",
		"pt": "A reunião obrigatória do Campus Cloud: enorme, de terno, com uma nuvem no lugar das pernas. Chega às 17h, e o fim do expediente só vem quando ele cair. Ele migra pelo mapa em disparada (a rota aparece no chão antes, e onde ele aterrissa fica uma nuvem de dados) e prende você a uma âncora com vendor lock-in: acerte a âncora e você fica livre. Com dois terços da vida, ele escala com réplicas que quase não levam dano; só a instância com a coroa conta, e a coroa pula. Quem sai da região dele paga egress. Com um terço da vida, um quarto da área em volta dele sai do ar e fica girando. Quem tenta cancelar ouve: o prazo de aviso prévio é… ilimitado.",
		"ja": "クラウド拠点の必須案件。スーツ姿の巨体で、足の代わりに雲。17時に現れ、倒すまで定時退社はできません。スプリントでマップを横断して移行し（進路は先に床に表示、着地点にはデータクラウドが残ります）、ベンダーロックインであなたをアンカーにつなぎます。アンカーを攻撃すれば自由の身。HP残り3分の2からはほとんどダメージを受けないレプリカでスケールアウト。数えるのは王冠をかぶったインスタンスだけで、王冠は飛び移ります。彼のリージョンを出るとエグレス料金を払うことに。HP残り3分の1からは周囲の4分の1が障害で落ち、回転し続けます。解約しようとすると「解約予告期間は……無期限です」。"},
	{"kind": EnemyTypes.WHALE, "event": "duty", "map": "halle",
		"de": "Der Pflichttermin in der Mining-Halle: ein riesiger Wal mit Münze, der über den Boden schwimmt. Kommt um 17 Uhr, und Feierabend ist erst, wenn er fällt. Sein Kurs läuft unten als Linie mit: Im Pump (Kurs steigt, die Münze glänzt) ist er groß und schnell und nimmt nur halben Schaden, dazu kommt ein FOMO-Schwarm; im Dump (Kurs fällt, die Münze wird matt) schrumpft er und nimmt doppelten. Der Kurs knickt eine Sekunde vor dem Wechsel. Beim Kurs-Sprint läuft er die rote Zickzacklinie ab, beim Rug Pull werden Teppiche weggezogen: runter davon! Ab der Hälfte teilt er sich (Halving) in zwei Wale mit gegenläufigem Kurs, ab einem Viertel kommen Airdrops: Goldene Kisten bringen Tokens, graue explodieren. Am Ende sagt er nur: Das ist nur eine Korrektur!",
		"en": "The mandatory meeting in the Mining Hall: a giant whale with a coin, swimming above the floor. Arrives at 5 PM, and quitting time only comes once he falls. His price runs along as a line at the bottom: in a pump (price rising, the coin shines) he is big and fast and takes only half damage, and a FOMO swarm joins in; in a dump (price falling, the coin goes dull) he shrinks and takes double. The line kinks one second before the switch. In his price sprint he runs the red zigzag line, in a rug pull the carpets get yanked away: get off them! At half health he splits (halving) into two whales with opposite prices, at a quarter come airdrops: gold crates bring tokens, grey ones explode. In the end all he says is: it's just a correction!",
		"es": "La reunión obligatoria en la Sala de minería: una ballena gigante con una moneda que nada sobre el suelo. Llega a las 17:00, y la hora de salida solo llega cuando cae. Su cotización corre abajo como una línea: en el pump (sube, la moneda brilla) es grande y rápido y solo recibe la mitad del daño, y llega un enjambre FOMO; en el dump (baja, la moneda se apaga) encoge y recibe el doble. La línea se quiebra un segundo antes del cambio. En su sprint de cotización recorre la línea roja en zigzag; en el rug pull tiran de las alfombras: ¡bájate de ellas! A mitad de vida se divide (halving) en dos ballenas con cotizaciones opuestas, y a un cuarto llegan airdrops: las cajas doradas traen tokens, las grises explotan. Al final solo dice: ¡solo es una corrección!",
		"zh": "挖矿大厅的强制会议：一头带着硬币的巨鲸，在地面上方游动。17 点出现，他倒下之前不能下班。他的币价会在下方以折线显示：拉盘时（价格上涨，硬币发光）他变大变快，只受一半伤害，还会引来一群 FOMO 的小弟；砸盘时（价格下跌，硬币变暗）他会缩小，受到双倍伤害。换向前一秒折线会先拐弯。币价冲刺时他会沿着红色锯齿线狂奔，地毯跑路时地毯会被抽走：快离开地毯！血量一半时他会分裂（减半）成两头币价相反的鲸鱼，剩四分之一时开始空投：金色箱子装着 Token，灰色箱子会爆炸。最后他只会说：这只是回调！",
		"pt": "A reunião obrigatória do Galpão de Mineração: uma baleia gigante com uma moeda, nadando acima do chão. Chega às 17h, e o fim do expediente só vem quando ela cair. A cotação dela corre junto como uma linha lá embaixo: no pump (cotação subindo, a moeda brilha), ela fica grande e rápida e só leva metade do dano, e ainda chega um enxame de FOMO; no dump (cotação caindo, a moeda fica fosca), ela encolhe e leva o dobro. A linha dá uma quebrada um segundo antes da virada. No sprint da cotação, ela percorre a linha vermelha em zigue-zague; no rug pull, os tapetes são puxados: saia de cima deles! Com metade da vida, ela se divide (halving) em duas baleias com cotações opostas; com um quarto, vêm os airdrops: caixas douradas trazem tokens, as cinzentas explodem. No fim, ela só diz: é só uma correção!",
		"ja": "マイニングホールの必須案件。コインを持った巨大なクジラが床の上を泳ぎます。17時に現れ、倒すまで定時退社はできません。相場は画面下に線で表示されます。パンプ中（相場上昇、コインが輝く）は大きく速く、ダメージは半分、さらにFOMOの群れが加わります。ダンプ中（相場下落、コインがくすむ）は縮んでダメージ2倍。切り替わる1秒前に線が折れます。相場スプリントでは赤いジグザグ線を駆け抜け、ラグプルでは敷物が引き抜かれます。すぐ降りて！HP半分で半減期を迎え、相場が逆に動く2頭に分裂。残り4分の1からはエアドロップ：金の箱はトークン入り、灰色の箱は爆発します。最後のひとことは「ただの調整局面だ！」"},
	{"kind": EnemyTypes.HOLDING, "more": [EnemyTypes.SHELL_CO, EnemyTypes.OWNER, EnemyTypes.MAILBOX], "event": "duty", "map": "oase",
		"de": "Der Pflichttermin in der Steueroase: eine Holding in drei Schachteln. Kommt um 17 Uhr, und Feierabend ist erst, wenn die letzte fällt. Zuerst ein Tresor auf Rädern, der Hütchenspiel spielt: Nur der Briefkasten mit dem Geldsack nimmt Schaden. Wandert der Sack, steht seine Bahn grün am Boden; wer drinsteht, wird gewaschen und verliert Tokens. Platzt der Tresor, springt die Briefkastenfirma heraus: Sie teleportiert zwischen den Briefkästen (das Ziel ist vorher markiert), wirft Kontoauszüge und ruft Strohmänner. Ganz innen sitzt der wirtschaftlich Berechtigte mit Zigarre und flieht: Stell ihn, nach 60 Sekunden gibt er auf. Alle 40 Sekunden hilft eine Betriebsprüfung: 6 Sekunden doppelter Schaden. Am Ende heißt es: Wir sind nur ein Briefkasten. Fragen Sie die Muttergesellschaft.",
		"en": "The mandatory meeting in the Tax Haven: a holding company in three boxes. Arrives at 5 PM, and quitting time only comes once the last one falls. First a safe on wheels playing a shell game: only the mailbox with the money bag takes damage. When the bag moves, its lane shows green on the floor; stand in it and you get laundered and lose tokens. When the safe bursts, the shell company jumps out: it teleports between the mailboxes (the target is marked first), throws bank statements and calls straw men. Deep inside sits the beneficial owner with a cigar, and he runs: catch him, after 60 seconds he gives up. Every 40 seconds a tax audit helps: 6 seconds of double damage. In the end: we're just a mailbox. Ask the parent company.",
		"es": "La reunión obligatoria en el Paraíso fiscal: una holding en tres cajas. Llega a las 17:00, y la hora de salida solo llega cuando cae la última. Primero una caja fuerte con ruedas que juega a los trileros: solo el buzón con la bolsa de dinero recibe daño. Cuando la bolsa se mueve, su trayectoria aparece en verde en el suelo; si estás dentro, te blanquean y pierdes tokens. Cuando revienta la caja fuerte, salta la empresa buzón: se teletransporta entre los buzones (el destino se marca antes), lanza extractos bancarios y llama a testaferros. En lo más hondo está el beneficiario real con su puro, y huye: atrápalo; a los 60 segundos se rinde. Cada 40 segundos ayuda una inspección fiscal: 6 segundos de daño doble. Al final: solo somos un buzón. Pregunte a la empresa matriz.",
		"zh": "避税天堂的强制会议：一家分成三层的控股公司。17 点出现，最后一层倒下之前不能下班。先是一个装着轮子的保险柜在玩猜杯子：只有装着钱袋的信箱会受伤害。钱袋移动时，它的路线会以绿色显示在地面上；站在上面会被洗钱，损失 Token。保险柜爆开后，空壳公司跳出来：它会在信箱之间传送（目标会提前标出），扔银行对账单，还会叫来稻草人。最里面是叼着雪茄的实际受益人，他会逃跑：抓住他，60 秒后他会投降。每 40 秒会有一次税务稽查帮忙：6 秒内双倍伤害。最后只听到：我们只是个信箱。去问母公司吧。",
		"pt": "A reunião obrigatória do Paraíso Fiscal: uma holding em três caixinhas. Chega às 17h, e o fim do expediente só vem quando a última cair. Primeiro, um cofre sobre rodas jogando o jogo dos copinhos: só a caixa postal com o saco de dinheiro leva dano. Quando o saco muda de lugar, a rota dele aparece verde no chão; quem estiver nela é lavado e perde tokens. Quando o cofre estoura, salta a Empresa de Fachada: ela se teletransporta entre as caixas postais (o destino é marcado antes), joga extratos bancários e chama laranjas. Bem lá no fundo está o Beneficiário Final, de charuto, e ele foge: encurrale-o, depois de 60 segundos ele desiste. A cada 40 segundos, uma auditoria fiscal ajuda: 6 segundos de dano em dobro. No fim, ouve-se: somos só uma caixa postal. Pergunte à empresa-mãe.",
		"ja": "タックスヘイブンの必須案件。3重の箱に入った持株会社です。最後の1つを倒すまで定時退社はできません（17時に出現）。まずは車輪付きの金庫がカップ当てゲーム：ダメージが通るのは金袋の入った郵便受けだけ。袋が移動するときは進路が床に緑で表示され、その上に立つとロンダリングされてトークンを失います。金庫が割れるとペーパーカンパニーが飛び出し、郵便受けの間をワープ（行き先は事前に表示）しながら取引明細を投げ、ダミー役員を呼びます。いちばん奥には葉巻をくわえた実質的支配者がいて、逃げ回ります。追い詰めれば60秒で降参。40秒ごとに税務調査が助けてくれます：6秒間ダメージ2倍。最後に「当社はただの郵便受けです。親会社にお問い合わせください」。"},
	# Geheimer Boss (Bosses.SECRETS): erst nach der ersten Begegnung zu sehen (Unlocks.boss_seen), vorher „???“ mit Hinweis
	{"kind": EnemyTypes.AVATAR_CEO, "more": [EnemyTypes.AVATAR_CLONE], "event": "duty", "map": "metaverse",
		"de": "Der Pflichttermin im Metaverse: ein riesiger schwebender Kopf, der durch Wände fliegt. Kommt um 17 Uhr, und Feierabend ist erst, wenn er fällt. Zuerst hält er eine Keynote: Folien als breite Laserbahnen quer übers Bild, gestrichelt angekündigt. Dann teilt er sich in sechs Köpfe, nur der echte hat Beine; ein Klon platzt mit Konfetti und ruft Avatare. Danach kippt die Welt alle acht Sekunden zwischen virtuell und echt (Countdown und Scanbalken): Wände kommen und gehen, Gegner der anderen Ebene sind Drahtgitter und harmlos. Zuletzt der Pivot to AI: Er kopiert deine stärkste Waffe und schießt sie zurück. Zwischen den Phasen stürzt seine Keynote ab.",
		"en": "The mandatory meeting in the Metaverse: a giant floating head that flies through walls. Arrives at 5 PM, and quitting time only comes once he falls. First he gives a keynote: slides as wide laser lanes across the screen, announced with dashed outlines. Then he splits into six heads, and only the real one has legs; a clone pops with confetti and calls avatars. After that the world flips between virtual and real every eight seconds (countdown and scan bar): walls come and go, enemies of the other layer are wireframes and harmless. Last comes the pivot to AI: he copies your strongest weapon and fires it back. Between phases his keynote crashes.",
		"es": "La reunión obligatoria en el Metaverso: una cabeza gigante flotante que atraviesa paredes. Llega a las 17:00, y la hora de salida solo llega cuando cae. Primero da una keynote: diapositivas como anchas franjas láser que cruzan la pantalla, anunciadas con contornos discontinuos. Luego se divide en seis cabezas y solo la de verdad tiene piernas; un clon revienta con confeti y llama a avatares. Después el mundo bascula cada ocho segundos entre lo virtual y lo real (cuenta atrás y barra de escaneo): las paredes aparecen y desaparecen, y los enemigos de la otra capa son de alambre e inofensivos. Al final llega el pivot to AI: copia tu arma más fuerte y te la devuelve. Entre fases, su keynote se cuelga.",
		"zh": "元宇宙的强制会议：一颗能穿墙飞行的巨大漂浮头颅。17 点出现，他倒下之前不能下班。他先开发布会：幻灯片化作横穿画面的宽激光带，会先以虚线框预告。接着他分裂成六颗头，只有真身长着腿；分身被打爆会撒出彩带并召来虚拟化身。之后世界每八秒在虚拟与现实之间切换（倒计时和扫描条）：墙壁时有时无，另一层的敌人变成线框，不会造成伤害。最后是转型 AI：他复制你最强的武器反射回来。阶段之间他的发布会会崩溃。",
		"pt": "A reunião obrigatória do Metaverso: uma cabeça gigante flutuante que atravessa paredes. Chega às 17h, e o fim do expediente só vem quando ele cair. Primeiro ele dá uma keynote: slides em forma de faixas largas de laser cruzando a tela, anunciadas com tracejado. Depois ele se divide em seis cabeças, e só a verdadeira tem pernas; um clone estoura em confete e chama avatares. Em seguida, o mundo alterna entre virtual e real a cada oito segundos (contagem regressiva e barra de escaneamento): paredes vêm e vão, e inimigos da outra camada viram wireframes inofensivos. Por fim, o pivot to AI: ele copia sua arma mais forte e atira de volta. Entre as fases, a keynote dele trava.",
		"ja": "メタバースの必須案件。壁をすり抜けて飛ぶ巨大な浮遊頭部です。17時に現れ、倒すまで定時退社はできません。まずはキーノート：スライドが画面を横切る太いレーザーとなり、点線で予告されます。次に6つの頭に分裂し、足があるのは本物だけ。クローンは紙吹雪とともに弾けてアバターを呼びます。その後、世界は8秒ごとに仮想と現実を行き来し（カウントダウンとスキャンバー）、壁が現れては消え、別レイヤーの敵はワイヤーフレームで無害。最後はAIへのピボット：あなたの最強の武器をコピーして撃ち返してきます。フェーズの合間にはキーノートがクラッシュします。"},
	{"kind": EnemyTypes.HFT, "event": "duty", "map": "handelssaal",
		"de": "Der Pflichttermin im Handelssaal: ein riesiger Roboter mit acht Monitoren als Kopf. Kommt um 17 Uhr, und Feierabend ist erst, wenn er fällt. Zuerst Front-Running: Ein Geisterbild zeigt, wohin er gleich läuft, und dort kauft er Tokens und Koffer weg. Was er schnappt, wird ein Schild. Dann Spoofing: Bahnen werden angekündigt, die meisten zieht er zurück; echt sind nur die mit Stempel. Ab 40 % Handelsstopp: Die Arena schrumpft zum Achteck, die Horde wartet am Rand, und er greift mit Orderlinien an. Zum Schluss der Margin Call: Im Bullenmarkt nimmt er mehr Schaden, im Bärenmarkt holt er sich Leben zurück.",
		"en": "The mandatory meeting on the Trading Floor: a giant robot with eight monitors for a head. Arrives at 5 PM, and quitting time only comes once he falls. First front-running: a ghost image shows where he is about to run, and there he buys up tokens and briefcases. Whatever he grabs becomes a shield. Then spoofing: lanes are announced, most of them he pulls back; only the ones with a stamp are real. From 40% a trading halt: the arena shrinks to an octagon, the horde waits at the edge, and he attacks with order lines. Finally the margin call: in a bull market he takes more damage, in a bear market he wins back health.",
		"es": "La reunión obligatoria en la Sala de mercados: un robot gigante con ocho monitores por cabeza. Llega a las 17:00, y la hora de salida solo llega cuando cae. Primero front-running: una imagen fantasma muestra adónde va a correr, y allí compra tokens y maletines. Lo que atrapa se convierte en escudo. Luego spoofing: se anuncian franjas y retira la mayoría; solo son reales las que llevan sello. Desde el 40 %, suspensión de la negociación: la arena se encoge hasta un octógono, la horda espera en el borde y él ataca con líneas de órdenes. Al final, el margin call: en mercado alcista recibe más daño, en mercado bajista recupera vida.",
		"zh": "交易大厅的强制会议：一个以八块显示器为头的巨型机器人。17 点出现，他倒下之前不能下班。先是抢先交易：一个虚影显示他即将跑向哪里，他会在那里买走代币和公文包。他抢到的东西会变成护盾。接着是幌骗：会预告几条通道，大多数会被他撤回；只有带印章的才是真的。血量降到 40% 时停牌：场地缩成八边形，怪群在边缘等待，他用订单线攻击。最后是追加保证金：牛市时他受到更多伤害，熊市时他会回血。",
		"pt": "A reunião obrigatória do Pregão: um robô gigante com oito monitores no lugar da cabeça. Chega às 17h, e o fim do expediente só vem quando ele cair. Primeiro, front-running: uma imagem fantasma mostra para onde ele vai correr, e lá ele compra todos os tokens e maletas. O que ele pega vira escudo. Depois, spoofing: rotas são anunciadas, e ele retira a maioria; só as que têm carimbo são de verdade. A partir de 40 % da vida, circuit breaker: a arena encolhe para um octógono, a horda espera na borda, e ele ataca com linhas de ordens. Por fim, a margin call: no mercado de alta ele leva mais dano, no de baixa ele recupera vida.",
		"ja": "取引フロアの必須案件。頭がモニター8台の巨大ロボットです。17時に現れ、倒すまで定時退社はできません。まずはフロントランニング：残像が行き先を示し、そこでトークンとケースを買い占めます。奪ったものは盾になります。次に見せ玉：いくつもの進路が予告されますが、大半は取り消し。本物はスタンプ付きのものだけ。HP40%からは売買停止：アリーナが八角形に縮み、群れは外周で待機し、彼は注文ラインで攻撃してきます。最後は追証：強気相場では受けるダメージが増え、弱気相場ではHPを取り戻します。"},
	{"kind": EnemyTypes.FRONTIER, "event": "duty", "map": "singularitaet",
		"de": "Der Pflichttermin in der Singularität und der letzte Endboss: das Frontier-Modell, ein Kern aus Licht mit kreisenden Ringen, größer als alles davor. Kommt um 17 Uhr, und Feierabend ist erst, wenn es fällt. Es hat dir die ganze Runde zugesehen. Im Pretraining sagt es voraus, wohin du läufst, und schlägt dort ein: Lauf anders als sonst. Im Fine-Tuning kombiniert es je zwei Angriffe anderer Endbosse. Im Alignment kämpfen 30 Sekunden lang ein paar Finance Bros auf deiner Seite (grünes Abzeichen mit Herz), und es greift schwächer an. In der Singularität schrumpft die Welt zu einem Ring um das Modell: Wellen aus Geschossen mit Lücken, und Schaden nimmt es nur, während es nachdenkt.",
		"en": "The mandatory meeting in the Singularity and the last final boss: the Frontier Model, a core of light with orbiting rings, bigger than anything before. Arrives at 5 PM, and quitting time only comes once it falls. It has been watching you all round. In pretraining it predicts where you will run and strikes there: move differently than usual. In fine-tuning it combines two attacks of other final bosses at a time. In alignment a few Finance Bros fight on your side for 30 seconds (green badge with a heart), and it attacks more weakly. In the singularity the world shrinks to a ring around the model: waves of bullets with gaps, and it only takes damage while it is thinking.",
		"es": "La reunión obligatoria en la Singularidad y el último jefe final: el Modelo Frontier, un núcleo de luz con anillos que giran, más grande que todo lo anterior. Llega a las 17:00, y la hora de salida solo llega cuando cae. Te ha estado observando toda la partida. En el preentrenamiento predice adónde vas a correr y golpea allí: muévete distinto de lo habitual. En el ajuste fino combina cada vez dos ataques de otros jefes finales. En el alineamiento, unos cuantos Finance Bros luchan de tu lado durante 30 segundos (insignia verde con un corazón) y él ataca con menos fuerza. En la singularidad el mundo se encoge hasta un anillo alrededor del modelo: oleadas de proyectiles con huecos, y solo recibe daño mientras piensa.",
		"zh": "奇点的强制会议，也是最后一个最终 Boss：前沿模型，一颗被旋转光环环绕的光核，比之前的一切都大。17 点出现，它倒下之前不能下班。它整局都在观察你。预训练阶段它会预测你要跑向哪里并在那里轰击：换一种你平时不会走的路线。微调阶段它每次组合两种其他最终 Boss 的攻击。对齐阶段会有几个 Finance Bro 站在你这边战斗 30 秒（带爱心的绿色徽章），它的攻击也会变弱。奇点阶段世界缩成围绕模型的一个圆环：带缺口的弹幕波，只有在它思考时才会受到伤害。",
		"pt": "A reunião obrigatória da Singularidade e o último boss final: o Modelo Frontier, um núcleo de luz com anéis em órbita, maior que tudo o que veio antes. Chega às 17h, e o fim do expediente só vem quando ele cair. Ele ficou observando você a partida inteira. No pretraining, ele prevê para onde você vai correr e ataca ali: corra diferente do normal. No fine-tuning, ele combina dois ataques de outros bosses finais de cada vez. No alignment, alguns Finance Bros lutam do seu lado por 30 segundos (distintivo verde com coração), e ele ataca mais fraco. Na singularidade, o mundo encolhe para um anel em volta do modelo: ondas de projéteis com brechas, e ele só leva dano enquanto está pensando.",
		"ja": "シンギュラリティの必須案件にして最後のラスボス、フロンティアモデル。回るリングをまとった光の核で、これまでの何よりも巨大です。17時に現れ、倒すまで定時退社はできません。このプレイの間、ずっとあなたを見ていました。事前学習ではあなたの行き先を予測してそこを撃ちます。いつもと違う動きを。ファインチューニングでは他のラスボスの攻撃を2つずつ組み合わせます。アライメントでは30秒間、数体のFinance Brosがあなたの味方として戦い（ハート付きの緑のバッジ）、攻撃も弱まります。シンギュラリティでは世界がモデルを囲むリングに縮みます。隙間のある弾幕の波が押し寄せ、ダメージが通るのは思考中だけです。"},
	{"kind": EnemyTypes.CEO_LEDER, "more": [EnemyTypes.BUYER], "event": "secret", "secret": true,
		"de": "Der geheime Boss der Überstunden in der Mining-Halle, mit großem Auftritt: The more you buy, the more you save! Erst muss die Lederjacke runter (sie hält einiges ab), dann er selbst. Er wirft Grafikkarten und ohne Jacke auch Chips (der Landeplatz leuchtet vorher rot) und ruft eine Warteschlange von Käufern: Wer bis zu ihm kommt, kauft, und er bekommt Leben zurück. Belohnung: ein dicker Koffer.",
		"en": "The secret overtime boss in the Mining Hall, with a big entrance: the more you buy, the more you save! First the leather jacket has to come off (it soaks up a lot), then him. He throws graphics cards, and without the jacket chips too (the landing spot glows red first), and calls a queue of buyers: anyone who reaches him buys, and he gets health back. Reward: a fat briefcase.",
		"es": "El jefe secreto de las horas extra en la Sala de minería, con gran entrada: the more you buy, the more you save! Primero hay que quitarle la chaqueta de cuero (aguanta bastante), luego a él. Lanza tarjetas gráficas y, sin chaqueta, también chips (el punto de impacto brilla antes en rojo), y llama a una cola de compradores: quien llega hasta él compra, y él recupera vida. Recompensa: un maletín gordo.",
		"zh": "挖矿大厅加班时的隐藏 Boss，登场排场很大：The more you buy, the more you save！先得扒掉他的皮夹克（能挡不少伤害），再打他本人。他会扔显卡，脱掉夹克后还会扔芯片（落点会先亮红），还会叫来一队买家：走到他面前的人都会买，他就会回血。奖励：一个厚厚的公文包。",
		"pt": "O boss secreto das horas extras no Galpão de Mineração, com entrada triunfal: The more you buy, the more you save! Primeiro a jaqueta de couro tem que sair (ela segura bastante coisa), depois ele. Ele arremessa placas de vídeo e, sem a jaqueta, também chips (o ponto de queda brilha vermelho antes) e chama uma fila de compradores: quem chega até ele compra, e ele recupera vida. Recompensa: uma maleta recheada.",
		"ja": "マイニングホールの残業に現れる隠しボス。登場は派手に「The more you buy, the more you save!」。まずはレザージャケットを脱がせ（かなりのダメージを防ぎます）、それから本人を。グラフィックボードを投げ、ジャケットを脱ぐとチップも投げます（着地点は先に赤く光ります）。さらに購入待ちの行列を呼び、彼のもとまでたどり着いた客が買うたびにHPが回復します。報酬：分厚いアタッシュケース。"},
	{"kind": EnemyTypes.YACHT_INVESTOR, "more": [EnemyTypes.BODYGUARD], "event": "secret", "secret": true, "seen": "boss:yacht",
		"de": "Der geheime Gast der Überstunden in der Steueroase: Ein Schiffshorn kündigt ihn an, dann legt seine Yacht an. Er wirft Champagnerkorken (die Landeplätze leuchten vorher als Ringe) und schickt Bodyguards, die sich zwischen ihn und dich stellen. Ab der Hälfte ist die Party vorbei: schneller, dazu ein Korkenregen rings um dich. Belohnung: ein dicker Koffer.",
		"en": "The secret overtime guest in the Tax Haven: a ship's horn announces him, then his yacht docks. He throws champagne corks (the landing spots light up as rings first) and sends bodyguards who stand between him and you. At half health the party is over: faster, plus a rain of corks all around you. Reward: a fat briefcase.",
		"es": "El invitado secreto de las horas extra en el Paraíso fiscal: lo anuncia una sirena de barco y luego atraca su yate. Lanza corchos de champán (los puntos de impacto se iluminan antes como anillos) y manda guardaespaldas que se ponen entre él y tú. A mitad de vida se acaba la fiesta: más rápido y con una lluvia de corchos a tu alrededor. Recompensa: un maletín gordo.",
		"zh": "避税天堂加班时的隐藏来客：先是一声船笛，然后他的游艇靠岸。他会扔香槟软木塞（落点会先亮起圆环），还会派保镖挡在你和他之间。血量一半时派对结束：他变得更快，还会在你周围下一场软木塞雨。奖励：一个厚厚的公文包。",
		"pt": "O convidado secreto das horas extras no Paraíso Fiscal: uma buzina de navio anuncia a chegada, e então o iate dele atraca. Ele arremessa rolhas de champanhe (os pontos de queda acendem como anéis antes) e manda guarda-costas que se colocam entre ele e você. Com metade da vida, a festa acaba: ele fica mais rápido, e ainda cai uma chuva de rolhas ao seu redor. Recompensa: uma maleta recheada.",
		"ja": "タックスヘイブンの残業に現れる隠しゲスト。汽笛が鳴り響き、ヨットが接岸します。シャンパンのコルクを投げ（着地点は先にリングで光ります）、ボディガードを送り込んで彼とあなたの間に立たせます。HPが半分を切るとパーティーはおしまい：速くなり、あなたの周りにコルクの雨が降ります。報酬：分厚いアタッシュケース。"},
	{"kind": EnemyTypes.HAUSMEISTER, "event": "secret", "secret": true, "seen": "boss:hausmeister",
		"de": "Der geheime Gast der Überstunden in der Singularität: Erst brummt irgendwo ein Staubsauger, dann kommt er. Um ihn liegt ein Sog-Kreis: Tokens und Funde darin saugt er weg (Koffer nicht), und wer drinsteht, wird sanft herangezogen. Er will an die Steckdose des Modells (Blitz-Zeichen, das Kabel zeigt den Weg). Steckt er ein, pulsiert das Licht ruhig, dann ist für ein paar Sekunden Stromausfall, und das immer wieder, bis er fällt. Dann lässt er einen dicken Koffer fallen, und aus dem Beutel kommt zurück, was er eingesaugt hat.",
		"en": "The secret overtime guest in the Singularity: first a vacuum cleaner hums somewhere, then he arrives. A suction circle surrounds him: he vacuums up tokens and finds inside it (not briefcases), and anyone standing in it gets gently pulled in. He wants to reach the model's power socket (lightning sign, the cable shows the way). Once he plugs in, the light pulses calmly, then there is a power cut for a few seconds, again and again until he falls. Then he drops a fat briefcase, and his bag gives back what he vacuumed up.",
		"es": "El invitado secreto de las horas extra en la Singularidad: primero zumba una aspiradora en algún sitio y luego llega él. Lo rodea un círculo de succión: aspira los tokens y hallazgos que hay dentro (los maletines no) y a quien esté dentro lo atrae suavemente. Quiere llegar al enchufe del modelo (señal de rayo, el cable marca el camino). Cuando enchufa, la luz pulsa con calma y luego hay un apagón de unos segundos, una y otra vez hasta que cae. Entonces suelta un maletín gordo y su bolsa devuelve lo que aspiró.",
		"zh": "奇点加班时的隐藏来客：先是某处传来吸尘器的嗡嗡声，然后他就来了。他周围有一个吸力圈：圈内的代币和掉落物都会被他吸走（公文包除外），站在圈里的人也会被慢慢吸过去。他想走到模型的插座那里（闪电标志，电线指明了方向）。一旦插上电，灯光会平缓地脉动，随后停电几秒钟，如此反复，直到他倒下。倒下时他会掉落一个大公文包，袋子里吸走的东西也会还回来。",
		"pt": "O convidado secreto das horas extras na Singularidade: primeiro um aspirador ronca em algum lugar, depois ele chega. Em volta dele há um círculo de sucção: ele aspira tokens e achados lá dentro (maletas, não), e quem estiver dentro é puxado de leve. Ele quer chegar à tomada do modelo (símbolo de raio, o cabo mostra o caminho). Quando ele pluga, a luz pulsa calma, e então vem um apagão de alguns segundos, de novo e de novo, até ele cair. Aí ele solta uma maleta recheada, e do saco dele volta tudo o que ele aspirou.",
		"ja": "シンギュラリティの残業に現れる隠しゲスト。どこかで掃除機がうなったら、彼の登場です。周りには吸引の円があり、中のトークンやドロップ品を吸い込み（アタッシュケースは除く）、中に立っていると少しずつ引き寄せられます。狙いはモデルのコンセント（稲妻マーク、ケーブルが道を示します）。差し込むと照明が穏やかに脈打ち、数秒間の停電。倒すまでこれが繰り返されます。倒すと分厚いアタッシュケースを落とし、袋からは吸い込んだものが戻ってきます。"},
]
## Hinweis auf den geheimen Boss, solange man ihn noch nicht getroffen hat (Enzyklopädie im Spiel und Infoseite: „???“)
const SECRET_HINT := {
	"de": "Ein geheimer Boss. Wer in der Mining-Halle Überstunden macht, lernt ihn vielleicht kennen.",
	"en": "A secret boss. Work overtime in the Mining Hall and you might meet him.",
	"es": "Un jefe secreto. Si haces horas extra en la Sala de minería, quizá lo conozcas.",
	"zh": "一个隐藏 Boss。在挖矿大厅加班，也许就能遇到他。",
	"pt": "Um boss secreto. Quem fizer hora extra no Galpão de Mineração talvez o conheça.",
	"ja": "隠しボス。マイニングホールで残業すると、出会えるかもしれません。",
}
## Hinweis auf den geheimen Gast der Steueroase (Yacht-Investor), solange man ihn noch nicht getroffen hat
const YACHT_HINT := {
	"de": "Ein geheimer Gast. Wer in der Steueroase Überstunden macht, lernt ihn vielleicht kennen.",
	"en": "A secret guest. Work overtime in the Tax Haven and you might meet him.",
	"es": "Un invitado secreto. Si haces horas extra en el Paraíso fiscal, quizá lo conozcas.",
	"zh": "一位隐藏来客。在避税天堂加班，也许就能遇到他。",
	"pt": "Um convidado secreto. Quem fizer hora extra no Paraíso Fiscal talvez o conheça.",
	"ja": "隠しゲスト。タックスヘイブンで残業すると、出会えるかもしれません。",
}
## Hinweis auf den geheimen Gast der Singularität (Hausmeister), solange man ihn noch nicht getroffen hat
const HAUSMEISTER_HINT := {
	"de": "Ein geheimer Gast. Wer in der Singularität Überstunden macht, lernt ihn vielleicht kennen.",
	"en": "A secret guest. Work overtime in the Singularity and you might meet him.",
	"es": "Un invitado secreto. Si haces horas extra en la Singularidad, quizá lo conozcas.",
	"zh": "一位隐藏来客。在奇点加班，也许就能遇到他。",
	"pt": "Um convidado secreto. Quem fizer hora extra na Singularidade talvez o conheça.",
	"ja": "隠しゲスト。シンギュラリティで残業すると、出会えるかもしれません。",
}
## Hinweis auf das Offshore-Konto (geheimer Gegenstand) und den Schließfach-Koffer, solange das Konto nicht gefunden ist
const OFFSHORE_HINT := {
	"de": "Ein geheimer Gegenstand. Wer den geheimen Gast der Steueroase besiegt, findet ihn vielleicht.",
	"en": "A secret item. Defeat the secret guest of the Tax Haven and you might find it.",
	"es": "Un objeto secreto. Si derrotas al invitado secreto del Paraíso fiscal, quizá lo encuentres.",
	"zh": "一件隐藏道具。击败避税天堂的隐藏来客，也许就能找到它。",
	"pt": "Um item secreto. Quem derrotar o convidado secreto do Paraíso Fiscal talvez o encontre.",
	"ja": "隠しアイテム。タックスヘイブンの隠しゲストを倒すと、見つかるかもしれません。",
}
const VAULT_HINT := {
	"de": "Ein geheimes Fundstück. Wer den geheimen Gast der Steueroase besiegt, findet es vielleicht.",
	"en": "A secret find. Defeat the secret guest of the Tax Haven and you might find it.",
	"es": "Un hallazgo secreto. Si derrotas al invitado secreto del Paraíso fiscal, quizá lo encuentres.",
	"zh": "一件隐藏拾取物。击败避税天堂的隐藏来客，也许就能找到它。",
	"pt": "Um achado secreto. Quem derrotar o convidado secreto do Paraíso Fiscal talvez o encontre.",
	"ja": "隠しドロップ。タックスヘイブンの隠しゲストを倒すと、見つかるかもしれません。",
}
## Hinweis auf die geheime Waffe (Die Grafikkarte) und ihre Entwicklung, solange sie noch nicht frei ist
const SECRET_WEAPON_HINT := {
	"de": "Eine geheime Waffe. Wer den geheimen Boss besiegt, findet sie vielleicht.",
	"en": "A secret weapon. Defeat the secret boss and you might find it.",
	"es": "Un arma secreta. Si derrotas al jefe secreto, quizá la encuentres.",
	"zh": "一件隐藏武器。击败隐藏 Boss，也许就能找到它。",
	"pt": "Uma arma secreta. Quem derrotar o boss secreto talvez a encontre.",
	"ja": "隠し武器。隠しボスを倒すと、見つかるかもしれません。",
}
## Hinweis auf das geheime Fundstück (Backofen), solange Die Grafikkarte nicht gefunden ist
const OVEN_HINT := {
	"de": "Ein geheimes Fundstück. Wer den geheimen Boss besiegt, findet es vielleicht.",
	"en": "A secret find. Defeat the secret boss and you might find it.",
	"es": "Un hallazgo secreto. Si derrotas al jefe secreto, quizá lo encuentres.",
	"zh": "一件隐藏拾取物。击败隐藏 Boss，也许就能找到它。",
	"pt": "Um achado secreto. Quem derrotar o boss secreto talvez o encontre.",
	"ja": "隠しドロップ。隠しボスを倒すと、見つかるかもしれません。",
}
## Was die Finance Bros besonders macht (Tactics)
const ENEMIES := {
	EnemyTypes.JUNIOR: {
		"de": "Kommt im Rudel, das im selben Takt wankt. Fällt einer, rennen die anderen kurz weg.",
		"en": "Comes in packs that sway in step. When one goes down, the others briefly run for it.",
		"es": "Viene en manada, que se tambalea al mismo compás. Si cae uno, los demás huyen un momento.",
		"zh": "成群结队，步调一致地摇摇晃晃。一个倒下，其他的会暂时逃开。",
		"pt": "Vem em bando, balançando no mesmo ritmo. Quando um cai, os outros saem correndo por um instante.",
		"ja": "同じリズムで揺れる群れで登場。1体倒れると、ほかは少しの間逃げ出します。"},
	EnemyTypes.BRO: {
		"de": "„Hast du mal kurz?“ Holt aus der Nähe kurz aus (Warndreieck, rote Bahn am Boden) und springt dann nach vorn. Zur Seite treten hilft.",
		"en": "“Got a sec?” Winds up when close (warning sign, red lane on the floor), then lunges forward. Step aside.",
		"es": "«¿Tienes un momento?» Cuando está cerca se prepara (triángulo de aviso, franja roja en el suelo) y luego se lanza hacia delante. Apártate a un lado.",
		"zh": "“有空吗，就一下？”靠近时会先蓄力（警告三角、地面上的红色路线），然后向前猛扑。往旁边一躲就行。",
		"pt": "“Tem um minutinho?” De perto, toma impulso (triângulo de aviso, rota vermelha no chão) e depois avança de uma vez. Dar um passo para o lado ajuda.",
		"ja": "「ちょっといい？」近づくと振りかぶり（警告マーク、床に赤い進路）、前へ飛びかかります。横によければ大丈夫。"},
	EnemyTypes.KRYPTO: {
		"de": "Rennt im Zickzack und schießt übers Ziel hinaus. Sein Tempo pumpt und fällt ab: Grün wird er schnell, rot langsam. Kommt auch im Schwarm.",
		"en": "Runs in zigzags and overshoots. His pace pumps and dumps: green means fast, red means slow. Also comes in swarms.",
		"es": "Corre en zigzag y se pasa de largo. Su ritmo sube y baja como el mercado: en verde es rápido, en rojo lento. También viene en enjambres.",
		"zh": "走之字形，还会冲过头。速度像行情一样忽涨忽跌：绿色时快，红色时慢。也会成群出现。",
		"pt": "Corre em zigue-zague e passa do alvo. A velocidade dele faz pump e dump: verde, fica rápido; vermelho, lento. Também vem em enxame.",
		"ja": "ジグザグに走り、目標を通り過ぎます。速度は相場のように乱高下：緑なら速く、赤なら遅い。群れで来ることも。"},
	EnemyTypes.BERATER: {
		"de": "Hält Abstand und wirft Präsentationsfolien (die Ziellinie zeigt, wohin) oder setzt ein Meeting an: Im violetten Kreis läuft man langsamer. Im Beraterkreis rückt er einfach näher. In der Steueroase im Urlaubsoutfit: Hawaiihemd, Shorts und Cocktail.",
		"en": "Keeps his distance and throws presentation slides (the aim line shows where) or calls a meeting: inside the purple circle you move slower. In a consultant circle he just closes in. In the tax haven he wears his holiday outfit: Hawaiian shirt, shorts and a cocktail.",
		"es": "Mantiene la distancia y lanza diapositivas de presentación (la línea de puntería muestra adónde) o convoca una reunión: dentro del círculo violeta te mueves más lento. En un círculo de consultores simplemente se acerca. En el paraíso fiscal va de vacaciones: camisa hawaiana, bermudas y un cóctel.",
		"zh": "保持距离，扔演示文稿幻灯片（瞄准线指出方向），或者召开会议：在紫色圆圈里你会走得更慢。在顾问圈里，他只会直接逼近。在避税天堂他换上度假装：夏威夷衬衫、短裤，手里拿着鸡尾酒。",
		"pt": "Mantém distância e joga slides de apresentação (a linha de mira mostra onde) ou marca uma reunião: dentro do círculo roxo, você anda mais devagar. Numa roda de consultores, ele simplesmente se aproxima. No Paraíso Fiscal, usa traje de férias: camisa havaiana, bermuda e drinque.",
		"ja": "距離を取ってプレゼン資料を投げるか（照準線が方向を示します）、会議を入れてきます。紫の円の中では移動が遅くなります。コンサル包囲網では、そのまま詰め寄ってきます。タックスヘイブンではバカンス仕様：アロハシャツに短パン、手にはカクテル。"},
	EnemyTypes.BANKER: {
		"de": "Bullenansturm: bleibt stehen, zeigt seine Bahn, stürmt geradeaus los und läuft danach aus. Schränke halten ihn auf.",
		"en": "Bull run: stops, shows his lane, charges straight ahead and then runs out of steam. Cabinets stop him.",
		"es": "Embestida de toro: se detiene, muestra su trayectoria, carga en línea recta y luego se queda sin fuelle. Los armarios lo frenan.",
		"zh": "牛市冲锋：停下，亮出路线，笔直冲出去，然后力竭。柜子能挡住他。",
		"pt": "Corrida dos touros: para, mostra a rota, dispara em linha reta e depois perde o embalo. Armários o seguram.",
		"ja": "ブル突撃：立ち止まって進路を示し、まっすぐ突進したあと失速します。キャビネットで止まります。"},
	EnemyTypes.PE: {
		"de": "Kommt von der Seite oder von hinten. Finance Bros im goldenen Ring um ihn sind abgesichert und nehmen weniger Schaden. Manchmal bleibt er stehen und ruft Kapital ab: Der Ring flackert rot und brennt dann kurz, wer drin steht, verliert etwas Leben. Fällt er vorher, ist der Ring weg.",
		"en": "Comes from the side or from behind. Finance bros inside the golden ring around him are backed and take less damage. Now and then he stops for a capital call: the ring flickers red, then burns for a moment, and anyone inside loses a bit of health. Take him out first and the ring is gone.",
		"es": "Viene de lado o por detrás. Los Finance Bros dentro del anillo dorado a su alrededor están protegidos y reciben menos daño. A veces se queda quieto y reclama capital: el anillo parpadea en rojo y luego quema un momento, y quien esté dentro pierde algo de vida. Si cae antes, el anillo desaparece.",
		"zh": "从侧面或背后袭来。他周围金色光环里的 Finance Bros 受到保护，承受的伤害更少。有时他会停下来催缴出资：光环先闪红光，然后短暂灼烧，站在里面会损失一点血量。他先倒下，光环就没了。",
		"pt": "Vem pelo lado ou por trás. Finance Bros dentro do anel dourado em volta dele estão garantidos e levam menos dano. De vez em quando, ele para e faz uma chamada de capital: o anel pisca vermelho e depois queima por um instante; quem estiver dentro perde um pouco de vida. Se ele cair antes, o anel some.",
		"ja": "横や背後から現れます。周囲の金色のリング内にいるFinance Brosは保証付きで、受けるダメージが減ります。ときどき立ち止まってキャピタルコール：リングが赤く明滅したあと一瞬燃え、中にいるとHPが少し減ります。その前に倒せばリングは消えます。"},
	EnemyTypes.TRAINEE: {
		"de": "Trainee aus dem Finance auf dem Bürostuhl. Kommt ab kurz nach 13 Uhr auf allen Karten zusätzlich zu allen anderen, gegen Feierabend immer mehr. Rutscht in Schüben heran, schneller als alle anderen: schiebt sich an, rollt übers Ziel hinaus, bremst kurz und schiebt wieder an. Im richtigen Moment zur Seite, dann rollt er vorbei.",
		"en": "A finance trainee on an office chair. From just after 1 PM he turns up on every map on top of everyone else, more and more toward closing time. Slides in bursts, faster than all the others: pushes off, rolls past his target, brakes briefly and pushes off again. Step aside at the right moment and he rolls right past.",
		"es": "Becario de finanzas en silla de oficina. Desde poco después de las 13:00 aparece en todos los mapas además de todos los demás, cada vez más hacia el cierre. Se desliza a impulsos, más rápido que todos los demás: se impulsa, se pasa de largo, frena un momento y vuelve a impulsarse. Apártate en el momento justo y pasará rodando de largo.",
		"zh": "坐着办公椅的财务管培生。13 点刚过，他就会在所有地图上额外出现，越接近下班越多。他一冲一冲地滑过来，比谁都快：蹬地加速，冲过头，短暂刹车，再蹬地。看准时机往旁边一闪，他就滑过去了。",
		"pt": "Trainee do financeiro numa cadeira de escritório. Pouco depois das 13h, começa a aparecer em todos os mapas, além de todos os outros, e cada vez mais perto do fim do expediente. Desliza em arrancadas, mais rápido que todo mundo: toma impulso, passa do alvo rolando, freia um pouco e toma impulso de novo. Desvie na hora certa e ele passa direto.",
		"ja": "オフィスチェアに乗った財務部の研修生。13時過ぎから全マップで他の敵に加えて現れ、定時が近づくほど増えていきます。誰よりも速く、断続的に滑ってきます：蹴り出し、目標を通り過ぎ、少しブレーキをかけ、また蹴り出す。タイミングよく横によければ、そのまま転がっていきます。"},
	EnemyTypes.MINI: {
		"de": "Hüpft in Sätzen auf dich zu, mit kurzen Pausen dazwischen. Die Heuschrecke spuckt sie aus.",
		"en": "Hops toward you in bursts with short pauses in between. The Locust spits them out.",
		"es": "Avanza a saltos hacia ti, con breves pausas entre medias. La Langosta los escupe.",
		"zh": "一蹦一蹦地向你扑来，中间有短暂停顿。蝗虫会把它们吐出来。",
		"pt": "Vem pulando na sua direção aos saltos, com pausas curtas entre eles. O Gafanhoto cospe esses aí.",
		"ja": "小刻みにぴょんぴょん跳ねて迫ってきます。合間には短い休み。ハゲタカが吐き出します。"},
	EnemyTypes.ORCHESTRATOR: {
		"de": "Macht nichts selbst: Er hält Abstand und schickt alle paar Sekunden Subagents los (Lichtpunkte am Boden, Warndreieck). Je Subagent unterwegs nimmt er weniger Schaden, Berichte machen ihn stärker. Ist sein Kontext voll, steht er kurz still und nimmt doppelten Schaden. Fällt er, werden seine Subagents zu Waisen.",
		"en": "Never does anything himself: keeps his distance and sends out subagents every few seconds (light spots on the floor, warning sign). Each subagent out on a job makes him take less damage, and reports make him stronger. When his context is full he stands still for a moment and takes double damage. Take him out and his subagents are orphaned.",
		"es": "No hace nada él mismo: mantiene la distancia y cada pocos segundos manda subagentes (puntos de luz en el suelo, triángulo de aviso). Cuantos más subagentes tiene fuera, menos daño recibe, y los informes lo hacen más fuerte. Cuando su contexto se llena, se queda quieto un momento y recibe el doble de daño. Si cae, sus subagentes quedan huérfanos.",
		"zh": "自己什么都不干：保持距离，每隔几秒派出子代理（地面光点、警告三角）。外出的子代理越多，他受到的伤害越少，汇报还会让他变强。上下文满了，他会站住不动一会儿，并承受双倍伤害。他倒下后，子代理都成了孤儿进程。",
		"pt": "Não faz nada sozinho: mantém distância e despacha subagentes a cada poucos segundos (pontos de luz no chão, triângulo de aviso). Cada subagente em missão faz ele levar menos dano, e relatórios o deixam mais forte. Quando o contexto dele enche, ele fica parado um instante e leva o dobro de dano. Se ele cair, os subagentes ficam órfãos.",
		"ja": "自分では何もしません。距離を取り、数秒ごとにサブエージェントを送り出します（床の光点、警告マーク）。出払っているサブエージェントが多いほど受けるダメージが減り、報告を受けるたびに強くなります。コンテキストがいっぱいになると少しの間立ち止まり、ダメージ2倍。倒すとサブエージェントは孤児になります。"},
	EnemyTypes.SUBAGENT: {
		"de": "Praktikant mit Lanyard und leerem Ausweis, unterwegs für den Orchestrator: Recherche (umkreist dich), Budget (saugt Tokens ein) oder Audit (streicht Pizza, Magnet oder Not-Aus). Der Faden zeigt, wohin er gehört; ein Kettentreffer kappt ihn.",
		"en": "An intern with a lanyard and a blank badge, out on a job for the orchestrator: research (circles you), budget (sucks up tokens) or audit (strikes a pizza, magnet or emergency stop). The thread shows who he belongs to; a chain hit cuts it.",
		"es": "Becario con lanyard y una acreditación en blanco, de recado para el orquestador: investigación (te rodea), presupuesto (aspira tokens) o auditoría (tacha una pizza, un imán o una parada de emergencia). El hilo muestra a quién pertenece; un golpe en cadena lo corta.",
		"zh": "挂着工牌绳、工牌空白的实习生，替编排器跑腿：调研（绕着你转）、预算（吸走 Token）或审计（划掉披萨、磁铁或紧急停止）。丝线显示他归谁管；连锁命中能把它切断。",
		"pt": "Estagiário de cordão no pescoço e crachá em branco, em missão para o Orquestrador: pesquisa (fica rodando em volta de você), orçamento (suga tokens) ou auditoria (corta pizza, ímã ou parada de emergência). O fio mostra a quem ele pertence; um acerto em cadeia o corta.",
		"ja": "ネックストラップに空欄の社員証を下げたインターン。オーケストレーターのお使い中です：調査（あなたの周りを回る）、予算（トークンを吸い取る）、監査（ピザ、マグネット、緊急停止を削除）。糸が所属先を示し、連鎖ヒットで断ち切れます。"},
	EnemyTypes.MINER: {
		"de": "Sucht sich in der Mining-Halle eine freie Stelle in deiner Nähe und baut dort acht Sekunden lang ein Rig (Ring mit Schraubenschlüssel über ihm, das Rig erscheint am Boden). Erledigst du ihn vorher, ist es verhindert und es gibt etwas extra. Sonst steht ein Rig mehr im Weg und heizt; zerschlagen bringt es Tokens.",
		"en": "In the Mining Hall he picks a free spot near you and spends eight seconds building a rig there (a ring with a wrench above him, the rig appears on the floor). Take him out first and it's stopped, with a little extra. Otherwise one more rig stands in the way and heats up; smash it for tokens.",
		"es": "En la Sala de minería busca un sitio libre cerca de ti y pasa ocho segundos montando allí un rig (un anillo con una llave inglesa sobre él, el rig aparece en el suelo). Si acabas con él antes, queda evitado y te llevas algo extra. Si no, hay un rig más en medio que calienta; rómpelo y suelta tokens.",
		"zh": "在挖矿大厅里，他会在你附近找块空地，花八秒组装一台矿机（头顶出现带扳手的进度环，地上浮现矿机）。抢先干掉他就能拦下，还有点额外奖励。否则就多一台挡路又发热的矿机；砸掉它会掉 Token。",
		"pt": "No Galpão de Mineração, procura um lugar livre perto de você e passa oito segundos montando ali um rig (anel com chave inglesa acima dele, o rig aparece no chão). Se você o derrubar antes, a obra é impedida e ainda rola um extra. Senão, tem mais um rig no caminho, esquentando; quebrá-lo rende tokens.",
		"ja": "マイニングホールであなたの近くの空き地を見つけ、8秒かけてリグを組み立てます（頭上にスパナ付きのリング、床にリグが現れます）。その前に倒せば阻止でき、ちょっとしたおまけも。間に合わなければリグが1台増えて道をふさぎ、熱を出します。壊せばトークンに。"},
	EnemyTypes.AVATAR: {
		"de": "Ein schwebender Kopf ohne Beine, ab 9:30 im Metaverse, manchmal in ganzen Wolken. Wenig Leben, aber er fliegt durch Hindernisse, die dich aufhalten. Beine kommen im nächsten Update.",
		"en": "A floating head without legs, in the Metaverse from 9:30, sometimes in whole clouds. Little health, but he flies straight through obstacles that stop you. Legs are coming in the next update.",
		"es": "Una cabeza flotante sin piernas, en el Metaverso desde las 9:30, a veces en nubes enteras. Poca vida, pero atraviesa los obstáculos que a ti te frenan. Las piernas llegan en la próxima actualización.",
		"zh": "一颗没有腿的漂浮头颅，9:30 起出现在元宇宙，有时成群结队。血不多，但能直接穿过挡住你的障碍物。腿会在下次更新里加上。",
		"pt": "Uma cabeça flutuante sem pernas, no Metaverso a partir das 9h30, às vezes em nuvens inteiras. Pouca vida, mas atravessa obstáculos que seguram você. As pernas vêm na próxima atualização.",
		"ja": "足のない浮遊する頭。9:30からメタバースに現れ、ときには群れで。HPは少ないものの、あなたを阻む障害物をすり抜けて飛んできます。足は次のアップデートで実装予定。"},
	EnemyTypes.INFLUENCER: {
		"de": "Mit Selfiestick und Ringlicht, ab 11 Uhr im Metaverse. Hält Abstand und macht alle Gegner in ihrem Ring schneller (Hype): Gehypte tragen eine rot-cyane Doppelkontur und ziehen Tempostriche hinter sich her. Zuerst erledigen.",
		"en": "With a selfie stick and ring light, in the Metaverse from 11 AM. Keeps her distance and makes every enemy inside her ring faster (hype): hyped ones wear a red and cyan double outline and leave speed lines behind. Take her out first.",
		"es": "Con palo de selfi y aro de luz, en el Metaverso desde las 11:00. Mantiene la distancia y hace más rápidos a todos los enemigos dentro de su anillo (hype): los que están en hype llevan un doble contorno rojo y cian y dejan líneas de velocidad. Acaba primero con ella.",
		"zh": "拿着自拍杆和环形补光灯，11 点起出现在元宇宙。她保持距离，让光环内的所有敌人加速（炒作）：被炒作的敌人带着红青双重描边，身后拖着速度线。优先干掉她。",
		"pt": "De pau de selfie e ring light, no Metaverso a partir das 11h. Mantém distância e deixa mais rápidos todos os inimigos dentro do anel dela (hype): os hypados ganham um contorno duplo vermelho e ciano e deixam rastros de velocidade. Derrube-a primeiro.",
		"ja": "自撮り棒とリングライトを手に、11時からメタバースに登場。距離を取り、リング内の敵すべてを加速させます（ハイプ）：ハイプ中の敵は赤とシアンの二重輪郭をまとい、スピード線を引きずります。最優先で倒しましょう。"},
	EnemyTypes.DAYTRADER: {
		"de": "Weißes Hemd, rote Weste, Headset und in jeder Hand ein Handy, ab kurz nach 9 Uhr im Handelssaal. Sein Tempo folgt dem Marktindex oben im Bild: Im Bullenmarkt rennt er, im Bärenmarkt schleicht er, und in der Börsenglocke ist es umgekehrt.",
		"en": "White shirt, red vest, a headset and a phone in each hand, on the Trading Floor from just after 9 AM. His speed follows the market index at the top of the screen: in a bull market he runs, in a bear market he crawls, and when the opening bell rings it's the other way round.",
		"es": "Camisa blanca, chaleco rojo, auriculares y un móvil en cada mano, en la Sala de mercados desde poco después de las 9:00. Su velocidad sigue al índice del mercado arriba en la pantalla: en mercado alcista corre, en mercado bajista se arrastra, y con la campana de la bolsa es al revés.",
		"zh": "白衬衫、红马甲、戴着耳麦，两只手各拿一部手机，9 点刚过就出现在交易大厅。他的速度跟随屏幕上方的市场指数：牛市里狂奔，熊市里慢吞吞，交易所钟声响起时则正好相反。",
		"pt": "Camisa branca, colete vermelho, headset e um celular em cada mão, no Pregão a partir de pouco depois das 9h. A velocidade dele segue o índice do mercado no alto da tela: no mercado de alta ele corre, no de baixa ele se arrasta, e quando toca o sino da bolsa é ao contrário.",
		"ja": "白シャツに赤ベスト、ヘッドセット、両手にスマホ。9時過ぎから取引フロアに登場。速度は画面上の市場指数に連動：強気相場では走り、弱気相場ではのろのろ。取引所の鐘が鳴っている間は逆になります。"},
	EnemyTypes.ALGO_BOT: {
		"de": "Kantiger Roboter mit Sichtband, ab 10:30 im Handelssaal, ab 12 Uhr in ganzen Reihen. Fährt nur auf den Linien eines unsichtbaren Rasters, waagerecht oder senkrecht, und biegt an Kreuzungen zur Figur ab. Sehr schnell, aber wenig Leben: Wer quer zu seiner Bahn ausweicht, ist sicher.",
		"en": "A boxy robot with a visor, on the Trading Floor from 10:30 AM, from noon in whole rows. Moves only along the lines of an invisible grid, horizontally or vertically, and turns toward you at crossings. Very fast but fragile: step out of his lane sideways and you're safe.",
		"es": "Robot cuadrado con visor, en la Sala de mercados desde las 10:30, desde las 12:00 en filas enteras. Solo se mueve por las líneas de una cuadrícula invisible, en horizontal o en vertical, y gira hacia ti en los cruces. Muy rápido, pero con poca vida: apártate de su carril de lado y estarás a salvo.",
		"zh": "方方正正的机器人，带一条视窗，10:30 起出现在交易大厅，12 点起成排出现。它只沿着一张看不见的网格线移动，横向或纵向，并在交叉口转向你。速度极快但血很少：横着躲开它的轨道就安全了。",
		"pt": "Robô quadradão com visor, no Pregão a partir das 10h30 e, a partir das 12h, em fileiras inteiras. Só anda nas linhas de uma grade invisível, na horizontal ou na vertical, e vira na direção do personagem nos cruzamentos. Muito rápido, mas com pouca vida: quem desvia para o lado da rota dele fica seguro.",
		"ja": "バイザー付きの角ばったロボット。10:30から取引フロアに、12時からは列をなして現れます。見えない格子の線上だけを縦か横に進み、交差点でキャラクターの方へ曲がります。とても速いもののHPは少なめ。進路と直角に避ければ安全です。"},
	EnemyTypes.AGENT: {
		"de": "Dunkler Anzug, Sonnenbrille, Knopf im Ohr, ab halb zehn in der Singularität. Kopiert die Fähigkeit des nächsten Gegners neben ihm: Sprung, Ansturm, Rutschen oder Folie und Meeting. Das Zeichen über seinem Kopf zeigt, was er gerade kann, und er holt sichtbar aus wie das Original.",
		"en": "Dark suit, sunglasses, an earpiece, in the Singularity from half past nine. Copies the ability of the nearest enemy next to him: lunge, charge, slide, or slides and meetings. The sign above his head shows what he can do right now, and he winds up visibly just like the original.",
		"es": "Traje oscuro, gafas de sol y pinganillo, en la Singularidad desde las 9:30. Copia la habilidad del enemigo más cercano: salto, embestida, deslizamiento o diapositiva y reunión. El símbolo sobre su cabeza muestra lo que puede hacer ahora, y toma impulso a la vista igual que el original.",
		"zh": "深色西装、墨镜、耳麦，9:30 起出现在奇点。他会复制身边最近敌人的能力：扑击、冲锋、滑行，或者幻灯片和会议。头顶的标志显示他现在会什么，蓄力时和原版一样看得见。",
		"pt": "Terno escuro, óculos escuros, ponto no ouvido, na Singularidade a partir das 9h30. Copia a habilidade do inimigo mais próximo: salto, investida, deslize ou slide e reunião. O símbolo acima da cabeça mostra o que ele sabe fazer no momento, e ele toma impulso bem à vista, igualzinho ao original.",
		"ja": "ダークスーツにサングラス、耳にはイヤホン。9:30からシンギュラリティに登場。いちばん近くの敵の能力をコピーします：飛びかかり、突進、滑走、またはスライドと会議。頭上のマークが今使える能力を示し、オリジナルと同じく目に見えて振りかぶります。"},
	EnemyTypes.SABOTEUR: {
		"de": "Dunkler Anzug, schwarze Mütze, Kabelschere in der Hand. Kommt nur in Rack 42 aus den Kabelschächten und läuft nicht zu dir, sondern zum Server. Steht er daneben, schneidet er ihm Leben ab: Fang ihn ab, bevor er ankommt.",
		"en": "Dark suit, black beanie, wire cutters in hand. Only shows up in Rack 42, crawling out of the cable shafts, and heads for the server instead of you. Once he's next to it, he cuts away its health: intercept him before he gets there.",
		"es": "Traje oscuro, gorro negro y unas tenazas en la mano. Solo aparece en el Rack 42, saliendo de los conductos de cables, y no va a por ti, sino a por el servidor. Si llega a su lado, le corta vida: intercéptalo antes de que llegue.",
		"zh": "深色西装、黑色毛线帽，手里拿着剪线钳。只在 Rack 42 里从电缆井钻出来，他不冲你来，而是直奔服务器。一旦站到服务器旁边，就会剪掉它的生命：在他赶到之前拦住他。",
		"pt": "Terno escuro, gorro preto, alicate de corte na mão. Só aparece no Rack 42, saindo dos dutos de cabos, e não vai atrás do personagem, e sim do servidor. Se chegar ao lado dele, corta a vida do servidor: intercepte-o antes que ele chegue.",
		"ja": "ダークスーツに黒いニット帽、手にはケーブルカッター。Rack 42 でだけケーブルシャフトから現れ、キャラクターではなくサーバーへ向かいます。隣にたどり着くとサーバーのHPを削るので、着く前に止めましょう。"},
	EnemyTypes.ADVISER: {
		"de": "Grau meliert, Brille, Akte unterm Arm, ab 11 Uhr in der Steueroase. Hält Abstand und gibt Finance Bros in seiner Nähe einen blauen Abschreibungs-Schild, der zwei Treffer schluckt; ein Faden zeigt, wen er schützt. Fällt er, sind alle seine Schilde weg: Erst ihn ausschalten lohnt sich.",
		"en": "Greying, glasses, a file under his arm, in the Tax Haven from 11 AM. Keeps his distance and gives nearby finance bros a blue write-off shield that soaks up two hits; a thread shows whom he protects. Once he falls, all his shields are gone: take him out first.",
		"es": "Canoso, con gafas y un expediente bajo el brazo, en el Paraíso fiscal desde las 11:00. Mantiene la distancia y da a los Finance Bros cercanos un escudo azul de amortización que aguanta dos golpes; un hilo muestra a quién protege. Si cae, desaparecen todos sus escudos: acaba primero con él.",
		"zh": "头发花白，戴眼镜，腋下夹着文件，11 点起出现在避税天堂。他保持距离，给附近的 Finance Bro 套上一层能挡两次攻击的蓝色摊销护盾；一根细线显示他在保护谁。他一倒，所有护盾都会消失：先干掉他最划算。",
		"pt": "Grisalho, de óculos, pasta debaixo do braço, no Paraíso Fiscal a partir das 11h. Mantém distância e dá aos Finance Bros por perto um escudo azul de depreciação que aguenta dois golpes; um fio mostra quem ele protege. Se ele cair, todos os escudos dele somem: vale a pena derrubá-lo primeiro.",
		"ja": "白髪まじりに眼鏡、小脇に書類。11時からタックスヘイブンに登場。距離を取り、近くのFinance Brosに2回分の攻撃を防ぐ青い減価償却シールドを与えます。糸が誰を守っているかを示します。倒せばシールドはすべて消えるので、先に片付ける価値あり。"},
	EnemyTypes.STROHMANN: {
		"de": "Sieht aus wie ein Finance Bro aus Stroh und flimmert durchscheinend, ab 12 Uhr in der Steueroase. Er hat keinen Körper: Geschosse verschwinden in ihm ohne Schaden. Lauf einfach hindurch, dann platzt er.",
		"en": "Looks like a finance bro made of straw and flickers, see-through, in the Tax Haven from noon. He has no body: projectiles vanish into him without doing damage. Just walk right through him and he pops.",
		"es": "Parece un Finance Bro de paja y parpadea, translúcido, en el Paraíso fiscal desde las 12:00. No tiene cuerpo: los proyectiles desaparecen en él sin hacer daño. Atraviésalo y revienta.",
		"zh": "看起来像个稻草做的 Finance Bro，半透明地闪烁着，12 点起出现在避税天堂。他没有实体：子弹打进去就没了，造成不了伤害。直接从他身上穿过去，他就会噗地一声消失。",
		"pt": "Parece um Finance Bro feito de palha e cintila, translúcido, no Paraíso Fiscal a partir das 12h. Ele não tem corpo: projéteis somem dentro dele sem causar dano. É só atravessá-lo andando que ele estoura.",
		"ja": "藁でできたFinance Broのような姿で、半透明にちらつきます。12時からタックスヘイブンに登場。実体がないので、弾は吸い込まれるだけでダメージになりません。そのまま突っ切れば、はじけて消えます。"},
	EnemyTypes.JETSKI: {
		"de": "Kommt in der Steueroase ab 13 Uhr nur bei Flut: rast im Wasser am Inselrand entlang und rammt, wer im Weg ist. Seine Bahn steht eine Sekunde vorher rot am Boden. Das Wasser bremst ihn nicht. Erledigt bringt er Tokens extra; geht die Flut zurück, fährt er weg.",
		"en": "In the Tax Haven from 1 PM, but only at high tide: races through the water along the edge of the island and rams anyone in his way. His lane shows red on the ground a second before. The water doesn't slow him down. Taken out, he drops extra tokens; when the tide goes out, he leaves.",
		"es": "En el Paraíso fiscal desde las 13:00, solo con marea alta: recorre a toda velocidad el agua junto a la orilla de la isla y embiste a quien se cruce. Su trayectoria aparece en rojo en el suelo un segundo antes. El agua no lo frena. Si acabas con él, suelta tokens de más; cuando baja la marea, se va.",
		"zh": "13 点起只在涨潮时出现在避税天堂：沿着岛边在水里飞驰，撞翻挡路的人。他的路线会提前一秒在地面上显示成红色。水拖不慢他。干掉他会额外掉 Token；退潮时他就开走了。",
		"pt": "No Paraíso Fiscal a partir das 13h, mas só na maré alta: dispara pela água ao longo da beira da ilha e atropela quem estiver no caminho. A rota dele aparece vermelha no chão um segundo antes. A água não o freia. Derrubado, ele rende tokens extras; quando a maré baixa, ele vai embora.",
		"ja": "13時からタックスヘイブンに、ただし満潮のときだけ登場。島の縁に沿って水上を疾走し、行く手にいる者をはね飛ばします。進路は1秒前に床に赤く表示。水でも減速しません。倒すとトークンを多めに落とし、潮が引くと去っていきます。"},
	EnemyTypes.NFT_BRO: {
		"de": "Zäher Finance Bro mit Pixelaffen-Schild, ab 12:30 in der Mining-Halle. Lässt ein glänzendes NFT mit doppeltem Wert fallen, aber die Hälfte davon platzt nach einer Sekunde: Wer zittert, ist ein Rug Pull.",
		"en": "A tougher finance bro with a pixel ape sign, in the Mining Hall from 12:30. Drops a shiny NFT worth double, but half of them burst after a second: if it shakes, it's a rug pull.",
		"es": "Un Finance Bro más duro con un cartel de mono pixelado, en la Sala de minería desde las 12:30. Suelta un NFT brillante que vale el doble, pero la mitad revienta al segundo: si tiembla, es un rug pull.",
		"zh": "更耐打的 Finance Bro，举着像素猿牌子，12:30 起出现在挖矿大厅。会掉一个价值翻倍的闪亮 NFT，但其中一半一秒后就会炸掉：会抖的就是 Rug Pull。",
		"pt": "Finance Bro casca-grossa com placa de macaco pixelado, no Galpão de Mineração a partir das 12h30. Solta um NFT brilhante que vale o dobro, mas metade deles estoura depois de um segundo: se está tremendo, é rug pull.",
		"ja": "ドット絵の猿の看板を掲げたタフなFinance Bro。12:30からマイニングホールに登場。価値2倍の光るNFTを落としますが、半分は1秒後にはじけます。震えているものはラグプル。"},
	EnemyTypes.SAAS: {
		"de": "Kommt mit dem Tablet nah heran und pitcht (Warndreieck, gestrichelte Vertragslinie). Wer dann noch daneben steht, hat ein Abo: Es kostet jede Sekunde Leben, bis der Vertriebler fällt. Danach hält er Abstand, das Abo-Symbol schwebt über ihm.",
		"en": "Comes up close with his tablet and pitches (warning sign, dashed contract line). Still standing next to him when he's done? Then you're subscribed: it costs health every second until the salesman goes down. After that he keeps his distance, the subscription icon floating above him.",
		"es": "Se acerca con su tablet y hace su pitch (triángulo de aviso, línea de contrato discontinua). ¿Sigues a su lado cuando acaba? Entonces tienes una suscripción: te cuesta vida cada segundo hasta que el vendedor cae. Después mantiene la distancia, con el icono de suscripción flotando sobre él.",
		"zh": "拿着平板凑近来推销（警告三角、虚线合同线）。他说完你还站在旁边？那你就订阅了：每秒都会掉血，直到销售倒下。之后他保持距离，订阅图标飘在头顶。",
		"pt": "Chega perto com o tablet e faz o pitch (triângulo de aviso, linha de contrato tracejada). Quem ainda estiver do lado depois disso ganhou uma assinatura: custa vida a cada segundo até o vendedor cair. Depois ele mantém distância, com o ícone da assinatura flutuando sobre ele.",
		"ja": "タブレットを手に近づいて売り込んできます（警告マーク、点線の契約ライン）。話が終わってもまだ隣にいたら、サブスク契約成立：営業を倒すまで毎秒HPが減ります。その後は距離を取り、頭上にサブスクのアイコンが浮かびます。"},
	EnemyTypes.HEDGE: {
		"de": "Trägt den Aktenkoffer. Kommt man ihm zu nahe, springt er weg („Short!“), aus der Entfernung wirft er einen Fächer aus drei Kurszetteln.",
		"en": "Carries the briefcase. Get too close and he jumps away (“Short!”); from a distance he throws a fan of three stock tickets.",
		"es": "Lleva el maletín. Si te acercas demasiado, salta lejos («¡Short!»); desde la distancia lanza un abanico de tres cotizaciones.",
		"zh": "拎着公文包。靠得太近他会跳开（“做空！”），在远处则甩出一扇三张的行情单。",
		"pt": "Carrega a maleta. Chegue perto demais e ele pula para longe (“Short!”); de longe, arremessa um leque de três papeletas de cotação.",
		"ja": "アタッシュケースを持っています。近づきすぎると飛びのき（「ショート！」）、離れたところからは3枚の売買伝票を扇状に投げてきます。"},
}
const PICKUPS := [
	{"id": "pizza", "de": ["Pizza", "Heilt. Steckt in Snackautomaten, Kisten und Champagnerkühlern."],
		"en": ["Pizza", "Heals. Found in vending machines, crates and champagne coolers."],
		"es": ["Pizza", "Cura. Está en máquinas expendedoras, cajas y cubiteras de champán."],
		"zh": ["披萨", "回血。零食贩卖机、箱子和香槟冰桶里都有。"],
		"pt": ["Pizza", "Cura. Fica dentro de máquinas de lanches, caixas e baldes de champanhe."],
		"ja": ["ピザ", "回復します。自販機、箱、シャンパンクーラーの中に入っています。"]},
	{"id": "magnet", "de": ["Magnet", "Zieht alle Tokens auf der Karte zu dir."],
		"en": ["Magnet", "Pulls every token on the map to you."],
		"es": ["Imán", "Atrae hacia ti todos los tokens del mapa."],
		"zh": ["磁铁", "把地图上所有 Token 吸到你身边。"],
		"pt": ["Ímã", "Puxa todos os tokens do mapa até você."],
		"ja": ["マグネット", "マップ上のトークンをすべて引き寄せます。"]},
	{"id": "notaus", "de": ["Not-Aus", "Hält alle Finance Bros im Bild kurz an."],
		"en": ["Emergency Stop", "Briefly freezes every finance bro on screen."],
		"es": ["Parada de emergencia", "Detiene un momento a todos los Finance Bros en pantalla."],
		"zh": ["紧急停止", "让画面中所有 Finance Bros 短暂停住。"],
		"pt": ["Parada de Emergência", "Paralisa por um instante todos os Finance Bros na tela."],
		"ja": ["緊急停止", "画面内のFinance Brosを少しの間止めます。"]},
	# Koffer-Jackpot (Game.drop_chest, seit 29.10.2026)
	{"id": "chest", "de": ["Aktenkoffer", "Lassen Hedgefonds-Manager und Bosse fallen: ein Upgrade, eine Entwicklung oder eine Fusion, von Bossen mehr. Mit Glück der Jackpot: drei Sachen (der Kofferöffner trägt dann lila Haare), selten fünf (Gold-Lila)."],
		"en": ["Briefcase", "Dropped by hedge fund managers and bosses: an upgrade, an evolution or a fusion, more from bosses. With luck, the jackpot: three things (the opener's hair turns purple), rarely five (gold and purple)."],
		"es": ["Maletín", "Lo sueltan los gestores de hedge fund y los jefes: una mejora, una evolución o una fusión, más si es de un jefe. Con suerte, premio gordo: tres cosas (el que lo abre lleva el pelo morado), rara vez cinco (dorado y morado)."],
		"zh": ["公文包", "对冲基金经理和 Boss 掉落：一次升级、一次进化或一次融合，Boss 掉的更多。运气好会中大奖：三件东西（开箱人会变成紫色头发），偶尔五件（金紫色）。"],
		"pt": ["Maleta", "Cai de Gestores de Hedge Fund e de bosses: um upgrade, uma evolução ou uma fusão; dos bosses, mais. Com sorte, o jackpot: três coisas (quem abre a maleta fica de cabelo roxo), raramente cinco (dourado e roxo)."],
		"ja": ["アタッシュケース", "ヘッジファンドマネージャーとボスが落とします。中身はアップグレード、進化、フュージョンのいずれかで、ボスからはもっと。運が良ければジャックポット：3つ（開けた人の髪が紫に）、まれに5つ（金と紫）。"]},
	# Merge-Request (Fusions-Fund, 30.11.2026): Das Bild heißt wie die Kennung (Zelle „merge“ im Atlas der Fundstücke)
	{"id": "merge", "de": ["Merge-Request", "Liegt einmal je Runde weit draußen: Gerücht, „?“ und Pfeil zeigen den Weg, hinlaufen genügt. Verschmilzt zwei Waffen, die zusammen eine Fusion ergeben, auch wenn sie noch nicht ausgebaut sind; ohne ein solches Paar wartet er und wirkt, sobald eines da ist."],
		"en": ["Merge Request", "Lies far out once per run: a rumor, a “?” and an arrow point the way, and just walking up to it is enough. Fuses two weapons that make a fusion together, even if they aren't maxed out yet; without such a pair it waits and kicks in as soon as you have one."],
		"es": ["Solicitud de fusión", "Aparece una vez por partida muy lejos: un rumor, un «?» y una flecha señalan el camino, y basta con acercarse. Fusiona dos armas que forman una fusión, aunque aún no estén al máximo; sin esa pareja espera y hace efecto en cuanto la tengas."],
		"zh": ["合并请求", "每局会在很远的地方出现一次：传闻、“?”和箭头会指路，走过去就能拿到。把能组成融合的两把武器融合在一起，哪怕它们还没练满；暂时没有这样的一对时，它会等着，一凑成就生效。"],
		"pt": ["Merge Request", "Aparece uma vez por partida, bem longe: o boato, o “?” e a seta mostram o caminho, e basta ir até lá. Funde duas armas que juntas formam uma fusão, mesmo que ainda não estejam no máximo; sem um par assim, ele espera e faz efeito assim que houver um."],
		"ja": ["マージリクエスト", "1プレイにつき1回、遠く離れた場所に現れます。うわさ、「？」、矢印が道を示し、たどり着くだけでOK。組み合わせるとフュージョンになる2つの武器を、まだ育ちきっていなくても融合します。そうしたペアがないときは待機し、そろった時点で発動します。"]},
	# Geheim (secret): bis Die Grafikkarte gefunden ist nur Schloss, „???“ und Hinweis (OVEN_HINT), auf der Infoseite immer
	{"id": "backofen", "secret": true,
		"de": ["Backofen", "Lässt der CEO in Leather Jacket beim ersten Sieg fallen: darin Die Grafikkarte, frisch gebacken (ab dann in der Beschaffung), und was sonst in seinem dicken Koffer wäre."],
		"en": ["Oven", "Dropped by the CEO in Leather Jacket the first time you beat him: inside is The Graphics Card, freshly baked (in Procurement from then on), plus whatever his fat briefcase would hold."],
		"es": ["Horno", "Lo suelta el CEO in Leather Jacket la primera vez que lo vences: dentro está la Tarjeta Gráfica, recién horneada (desde entonces en Compras), y lo que llevaría su maletín gordo."],
		"zh": ["烤箱", "第一次击败 CEO in Leather Jacket 时他会掉落：里面是刚烤好的显卡（之后可在采购里买到），还有他那个厚公文包里本该有的东西。"],
		"pt": ["Forno", "Cai do CEO in Leather Jacket na primeira vitória contra ele: dentro, A Placa de Vídeo, fresquinha do forno (dali em diante nas Compras), e o que mais viria na maleta recheada dele."],
		"ja": ["オーブン", "CEO in Leather Jacketを初めて倒したときに落とします。中には焼きたてのグラフィックボード（以後、調達に並びます）と、本来の分厚いアタッシュケースの中身。"]},
	# Geheim: bis das Offshore-Konto gefunden ist nur Schloss, „???“ und Hinweis (VAULT_HINT), auf der Infoseite immer
	{"id": "schliessfach", "secret": true, "hint": "vault",
		"de": ["Schließfach-Koffer", "Lässt der Yacht-Investor beim ersten Sieg fallen: darin der Schlüssel zum Bankschließfach, also das Offshore-Konto (ab dann im Pool der Gegenstände), und was sonst in seinem dicken Koffer wäre."],
		"en": ["Safe-Deposit Case", "Dropped by the Yacht Investor the first time you beat him: inside is the key to a safe-deposit box, so the Offshore Account (in the item pool from then on), plus whatever his fat briefcase would hold."],
		"es": ["Maletín de la caja de seguridad", "Lo suelta el Inversor del yate la primera vez que lo vences: dentro está la llave de una caja de seguridad, o sea, la Cuenta offshore (desde entonces entre los objetos), y lo que llevaría su maletín gordo."],
		"zh": ["保险箱公文包", "第一次击败游艇投资人时他会掉落：里面是银行保险箱的钥匙，也就是离岸账户（之后会出现在道具池里），还有他那个厚公文包里本该有的东西。"],
		"pt": ["Maleta do Cofre", "Cai do Investidor do Iate na primeira vitória contra ele: dentro, a chave do cofre do banco, ou seja, a Conta Offshore (dali em diante no pool de itens), e o que mais viria na maleta recheada dele."],
		"ja": ["貸金庫ケース", "ヨット投資家を初めて倒したときに落とします。中には貸金庫の鍵、つまりオフショア口座（以後、アイテムプールに入ります）と、本来の分厚いアタッシュケースの中身。"]},
	{"id": "cache", "de": ["Token-Cache", "Währung fürs Upskilling, bleibt über die Runde hinaus."],
		"en": ["Token Cache", "Currency for upskilling, kept beyond the run."],
		"es": ["Caché de tokens", "Moneda para el upskilling, se conserva más allá de la partida."],
		"zh": ["Token 缓存", "用于进修的货币，局结束后依然保留。"],
		"pt": ["Cache de Tokens", "Moeda para o Upskilling, continua com você depois da partida."],
		"ja": ["トークンキャッシュ", "アップスキリング用の通貨。プレイが終わっても残ります。"]},
]
const PROPS := [
	{"pic": "snack", "de": ["Snackautomat", "Zerschlagen: Pizza, Magnet oder Not-Aus."], "en": ["Vending Machine", "Smash it: pizza, magnet or emergency stop."], "es": ["Máquina expendedora", "Rómpela: pizza, imán o parada de emergencia."], "zh": ["零食贩卖机", "砸开它：披萨、磁铁或紧急停止。"], "pt": ["Máquina de Lanches", "Quebre: pizza, ímã ou parada de emergência."], "ja": ["自販機", "壊すと：ピザ、マグネット、緊急停止のどれか。"]},
	{"pic": "crate", "de": ["Restposten-Kiste", "Steht in der Geisterfabrik herum, mit noch mehr drin."], "en": ["Clearance Crate", "Lying around the ghost factory, with even more inside."], "es": ["Caja de restos de stock", "Tirada por la fábrica fantasma, con aún más dentro."], "zh": ["清仓箱", "散落在幽灵工厂里，里面东西更多。"], "pt": ["Caixa de Saldão", "Fica largada pela Fábrica Fantasma, com ainda mais coisa dentro."], "ja": ["在庫処分箱", "幽霊工場に転がっています。中身はさらに多め。"]},
	{"pic": "rig", "de": ["Mining-Rig", "Baut ein Miner in der Mining-Halle. Steht im Weg und heizt; zerschlagen wird es verkauft: Tokens."], "en": ["Mining Rig", "Built by a miner in the Mining Hall. Stands in the way and heats up; smash it and it gets sold: tokens."], "es": ["Rig de minería", "Lo monta un minero en la Sala de minería. Estorba y calienta; si lo rompes, se vende: tokens."], "zh": ["矿机", "挖矿大厅里由矿工组装。挡路又发热；砸掉就会被卖掉：掉 Token。"], "pt": ["Rig de Mineração", "Montado por um Minerador no Galpão de Mineração. Fica no caminho e esquenta; quebrado, é vendido: tokens."], "ja": ["マイニングリグ", "マイニングホールでマイナーが組み立てます。道をふさいで熱を出します。壊すと売り払われてトークンに。"]},
	{"pic": "champagne", "de": ["Champagnerkühler", "In der Konzernzentrale, für die Feier nach dem Deal."], "en": ["Champagne Cooler", "In the corporate HQ, for the party after the deal."], "es": ["Cubitera de champán", "En la sede central, para la fiesta tras cerrar el trato."], "zh": ["香槟冰桶", "在集团总部，用来庆祝交易达成后的派对。"], "pt": ["Balde de Champanhe", "Na Matriz, para a festa depois do negócio fechado."], "ja": ["シャンパンクーラー", "本社にあります。商談成立後のパーティー用。"]},
]


## Alle Abschnitte in einer Sprache („de“, „en“, „es“, „zh“, „pt“, leer: die eingestellte), wie sie in build/seite_daten.json stehen.
## Bilder sind dort Dateinamen („img“, in „more“ die weiteren Köpfe eines Bosses); images bekommt zu jedem Namen
## [Textur, Ausschnitt], damit der Export sie schreiben und das Panel sie zeigen kann. Die Sprache gilt nur hier drin.
static func collect(code: String = "", images: Variant = null) -> Dictionary:
	var pictures: Dictionary = images if images is Dictionary else {}
	var language_before := Lang.current
	if code != "":
		Lang.use(code)
	code = Lang.code()
	var heroes: Array = []
	# Nur spielbare Figuren: die geplanten zeigt allein die Figurenwahl (gesperrt, „Bald“)
	for hero in Characters.playable():
		var texture := Characters.texture(hero["id"])
		heroes.append({"id": hero["id"], "name": hero["name"], "role": Lang.t(hero["role"]),
			"group": Lang.t(Characters.GROUP_NAMES.get(hero["group"], "")), "hp": int(hero["hp"]),
			"speed": int(round(float(hero["move"]) * 100.0)), "weapon": Lang.t(Items.WEAPONS[hero["weapon"]]["name"]),
			"weapon_id": hero["weapon"], "perks": hero.get("perks", []).map(func(p: String) -> String: return Lang.t(p)),
			"text": Lang.t(hero["text"]),
			"img": _image(pictures, "held_%s.png" % hero["id"], texture, Rect2(0, 0, 24, texture.get_height()))})
	var weapons: Array = []
	for id in Items.WEAPONS:
		var w: Dictionary = Items.WEAPONS[id]
		var fusion := Items.fusion_of(id)
		# Seit 0.17: von Anfang an im Pool oder Bedingung und Preis in der Beschaffung (Unlocks.WEAPONS, Skills.WEAPONS)
		var unlock: String = Lang.t(Unlocks.WEAPONS[id]["text"]) if Unlocks.WEAPONS.has(id) else ""
		weapons.append({"id": id, "name": Lang.t(w["name"]), "text": Lang.t(w["text"]),
			"partner": Lang.t(Items.PASSIVES[w["partner"]]["name"]), "partner_id": w["partner"],
			"evolution": Lang.t(Items.EVOLUTIONS[w["evolution"]]["name"]), "evolution_id": w["evolution"],
			"fusion": Lang.t(Items.FUSIONS[fusion]["name"]) if fusion != "" else "", "fusion_id": fusion,
			"img": _icon(pictures, id), "open": id in Skills.OPEN_WEAPONS, "unlock": unlock,
			"price": Skills.price(Skills.weapon_key(id), 0)})
		if id in Items.SECRET:
			# Geheim: im Spiel „???“ bis zum ersten Sieg über den CEO in Leather Jacket, auf der Infoseite immer
			weapons[weapons.size() - 1].merge({"secret": true, "hint": SECRET_WEAPON_HINT[code], "lock": _icon(pictures, "schloss")})
	var evolutions: Array = []
	for id in Items.EVOLUTIONS:
		var e: Dictionary = Items.EVOLUTIONS[id]
		var partner: String = Items.WEAPONS[e["from"]]["partner"]
		evolutions.append({"id": id, "name": Lang.t(e["name"]), "text": Lang.t(e["text"]),
			"from": Lang.t(Items.WEAPONS[e["from"]]["name"]), "from_id": e["from"],
			"partner": Lang.t(Items.PASSIVES[partner]["name"]), "partner_id": partner, "img": _icon(pictures, id)})
		if id in Items.SECRET_EVOLUTIONS:
			evolutions[evolutions.size() - 1].merge({"secret": true, "hint": SECRET_WEAPON_HINT[code], "lock": _icon(pictures, "schloss")})
	var fusions: Array = []
	for id in Items.FUSIONS:
		var f: Dictionary = Items.FUSIONS[id]
		fusions.append({"id": id, "name": Lang.t(f["name"]), "text": Lang.t(f["text"]),
			"from": f["from"].map(func(w: String) -> String: return Lang.t(Items.WEAPONS[w]["name"])),
			"from_ids": f["from"], "img": _icon(pictures, id)})
	var passives: Array = []
	for id in Items.PASSIVES:
		var p: Dictionary = Items.PASSIVES[id]
		var weapon := Items.passive_partner_of(id)
		var set := Items.set_of(id)
		passives.append({"id": id, "name": Lang.t(p["name"]), "text": Lang.t(p["text"]), "max": int(p["max"]),
			"weapon": Lang.t(Items.WEAPONS[weapon]["name"]) if weapon != "" else "", "weapon_id": weapon,
			"set": Lang.t(Items.SETS[set]["name"]) if set != "" else "", "set_id": set, "img": _icon(pictures, id)})
		# Geheim (Offshore-Konto): bis zum Fund nur Schloss, „???“ und Hinweis, auf der Infoseite immer
		if id in Items.SECRET_PASSIVES:
			passives[passives.size() - 1].merge({"secret": true, "hint": OFFSHORE_HINT[code], "lock": _icon(pictures, "schloss")})
	var sets: Array = []
	for id in Items.SETS:
		var s: Dictionary = Items.SETS[id]
		sets.append({"id": id, "name": Lang.t(s["name"]), "text": Lang.t(s["text"]),
			"parts": s["parts"].map(func(p: String) -> String: return Lang.t(Items.PASSIVES[p]["name"])),
			"part_ids": s["parts"]})
	var enemies: Array = []
	for kind in ENEMY_KINDS:
		var entry := _enemy(pictures, kind)
		entry["text"] = ENEMIES[kind][code]
		# Kartenkleidung (EnemyTypes.OUTFITS): das zweite Bild darunter, etwa der Berater im Urlaubsoutfit
		for map_id in EnemyTypes.OUTFITS:
			if EnemyTypes.OUTFITS[map_id].has(kind):
				entry["more"] = entry.get("more", []) + [_image(pictures, "gegner_%d_%s.png" % [kind, map_id], Art.ENEMIES,
					Rect2(0, int(EnemyTypes.OUTFITS[map_id][kind]) * 32, 24, 32))]
		enemies.append(entry)
	var bosses: Array = []
	for boss in BOSSES:
		var entry := _enemy(pictures, boss["kind"])
		entry["more"] = boss.get("more", []).map(func(kind: int) -> String: return _enemy(pictures, kind)["img"])
		entry["twins"] = boss.get("twins", false)
		if boss["kind"] in Bosses.BOARD:
			# Drei Köpfe zu je diesem Leben
			entry["hp"] = "%d × %d" % [Bosses.BOARD.size(), int(entry["hp"])]
		if boss.has("map"):
			entry["model"] = Maps.label(Maps.get_map(boss["map"]))
		entry["text"] = boss[code]
		if boss.get("secret", false):
			# Geheim: Die Enzyklopädie im Spiel zeigt ihn erst nach der ersten Begegnung, die Infoseite nie (nur „???“)
			entry["secret"] = true
			match int(boss["kind"]):
				EnemyTypes.YACHT_INVESTOR:
					entry["hint"] = YACHT_HINT[code]
				EnemyTypes.HAUSMEISTER:
					entry["hint"] = HAUSMEISTER_HINT[code]
				_:
					entry["hint"] = SECRET_HINT[code]
			entry["seen"] = str(boss.get("seen", Unlocks.SECRET_SEEN))
			entry["lock"] = _icon(pictures, "schloss")
			entry["time"] = Lang.t("Überstunden")
		if boss["event"] == "duty":
			# Pflichttermin um 17 Uhr (Spawner fügt ihn je Runde an, er steht nicht in EVENTS)
			entry["time"] = Fmt.clock(Game.RUN_LENGTH)
		for event in Spawner.EVENTS:
			if event[1] == boss["event"]:
				# Auf fünf Minuten der Bürouhr gerundet (11:30 statt 11:29)
				entry["time"] = Fmt.clock(snappedf(event[0], 300.0 / Fmt.OFFICE_PACE))
				break
		bosses.append(entry)
	var maps: Array = []
	for map in Maps.LIST:
		var card := Art.postcard(map["id"])
		# Ab Ebene 2: Endboss um 17 Uhr, dazu die Kartenregel und die Altlasten um 16 Uhr
		var duty := Maps.has_duty(map["id"])
		var legacy: Array = Maps.legacy(map["id"]).map(func(key: String) -> String:
			var body := Maps.legacy_body(map["id"], key)
			return Lang.t(EnemyTypes.TYPES[int(Bosses.finale_info(key)["kind"]) if body < 0 else body]["name"]))
		maps.append({"id": map["id"], "model": Maps.place(map), "name": Lang.t(map["name"]),
			"role": Lang.t(map["role"]), "text": Lang.t(map["text"]),
			"finale": Lang.t(EnemyTypes.TYPES[boss_of_map(map["id"])]["name"]),
			"finale_time": Fmt.clock(Game.RUN_LENGTH if duty else 788.0), "rule": Lang.t(str(map.get("rule", ""))),
			"legacy": legacy, "legacy_time": Fmt.clock(788.0), "img": _image(pictures, "karte_%s.png" % map["id"], card.atlas, card.region)})
	var pickups: Array = []
	for pickup in PICKUPS:
		pickups.append({"id": pickup["id"], "name": pickup[code][0], "text": pickup[code][1],
			"img": _image(pictures, "item_%s.png" % pickup["id"], Art.ITEMS, Art.item_rect(pickup["id"]))})
		if pickup.get("secret", false):
			var hint: Dictionary = VAULT_HINT if str(pickup.get("hint", "")) == "vault" else OVEN_HINT
			pickups[pickups.size() - 1].merge({"secret": true, "hint": hint[code], "lock": _icon(pictures, "schloss")})
	for prop in PROPS:
		var pic := Achievements.picture({"pic": [prop["pic"]]}, true)
		pickups.append({"id": prop["pic"], "name": prop[code][0], "text": prop[code][1],
			"img": _image(pictures, "prop_%s.png" % prop["pic"], pic[0], pic[1])})
	# Praktikanten (seit 09.12.2026, Wunsch von chrizz): einer je Ort; im Spiel bis zum Fund nur Schloss, „???“, Fundort
	# und Hinweis (EncyclopediaPanel), auf der Infoseite immer ganz
	var interns: Array = []
	for intern in Interns.LIST:
		var strip := Interns.texture(intern["id"])
		var map: Dictionary = Maps.get_map(intern["map"])
		var entry := {"id": intern["id"], "name": intern["name"], "title": Lang.t(intern["title"]),
			"aura": Lang.t(intern["aura_name"]), "text": Lang.t(intern["text"]), "map": intern["map"],
			"place": Maps.place(map), "hint": Lang.t("Wartet weit draußen, das Gerücht zu Beginn der Runde verrät die Richtung."),
			"lock": _icon(pictures, "schloss")}
		if strip != null:
			entry["img"] = _image(pictures, "praktikant_%s.png" % intern["id"], strip,
				Rect2(0, 0, strip.get_width() / 6.0, strip.get_height()))
		interns.append(entry)
	Lang.use(language_before)
	return {"heroes": heroes, "weapons": weapons, "evolutions": evolutions, "fusions": fusions, "passives": passives,
		"sets": sets, "enemies": enemies, "bosses": bosses, "maps": maps, "pickups": pickups, "interns": interns}


## Der Endboss eines Models (Art in EnemyTypes, Eintrag unter den Bossen; solange er gebaut wird, der Probelauf).
static func boss_of_map(map_id: String) -> int:
	return int(Bosses.finale_info(Maps.finale(map_id))["kind"])


## Das Model, dessen Endboss diese Art ist, sonst leer.
static func map_of_boss(kind: int) -> String:
	for map in Maps.LIST:
		if boss_of_map(map["id"]) == kind:
			return map["id"]
	return ""


## Name, Werte und Bild eines Gegners. Bosse mit eigenem Bild (CFO, Heuschrecke, die Endbosse der anderen Models)
## zeigen ihr erstes Laufbild.
static func _enemy(pictures: Dictionary, kind: int) -> Dictionary:
	var type: Dictionary = EnemyTypes.TYPES[kind]
	var look := picture(kind)
	return {"kind": kind, "name": Lang.t(type["name"]), "hp": int(type["hp"]), "speed": int(type["speed"]),
		"power": int(type["power"]), "img": _image(pictures, "gegner_%d.png" % kind, look[0], look[1])}


## Bild einer Sorte im Stand (erstes Laufbild) als [Textur, Ausschnitt]; auch für den Abspann (CreditsShow).
static func picture(kind: int) -> Array:
	var type: Dictionary = EnemyTypes.TYPES[kind]
	var texture: Texture2D = Art.ENEMIES
	var region := Rect2(0, int(type["row"]) * 32, 24, 32)
	match type.get("texture", ""):
		"cfo":
			texture = Art.CFO
			region = Rect2(0, 0, 24, 32)
		"locust":
			texture = Art.LOCUST
			region = Rect2(0, 0, 32, 40)
		"outsourcer", "liquidator":
			texture = Art.OUTSOURCER if type["texture"] == "outsourcer" else Art.LIQUIDATOR
			region = Rect2(0, 0, 24, 32)
		"hyperscaler":
			texture = Art.HYPERSCALER
			region = Rect2(0, int(type["row"]) * 32, 24, 32)
		"whale":
			texture = Art.WHALE
			region = Rect2(0, 0, Art.WHALE.get_width() / Enemies.COLUMNS, 32)
		"ceo_leder":
			texture = Art.CEO_LEDER
			region = Rect2(0, 0, 24, 32)
		"jetski":
			texture = Art.JETSKI
			region = Rect2(0, 0, Art.JETSKI.get_width() / Enemies.COLUMNS, 32)
		"avatar_ceo":
			texture = Art.AVATAR_CEO
			region = Rect2(0, int(type["row"]) * 40, 40, 40)
		"hft":
			texture = Art.HFT
			region = Rect2(0, int(type["row"]) * 64, 56, 64)
		"frontier":
			texture = Art.FRONTIER
			region = Rect2(0, int(type["row"]) * 84, 76, 84)
		"hausmeister":
			texture = Art.HAUSMEISTER
			region = Rect2(0, 0, 24, 32)
		"holding":
			texture = Art.HOLDING
			region = Rect2(0, int(type["row"]) * 32, Art.HOLDING.get_width() / Enemies.COLUMNS, 32)
		"board":
			texture = Art.BOARD
			region = Rect2(0, int(type["row"]) * 32, 24, 32)
	return [texture, region]


static func _icon(pictures: Dictionary, id: String) -> String:
	var icon := Art.icon(id)
	return _image(pictures, "icon_%s.png" % id, icon.atlas, icon.region)


## Bild unter seinem Dateinamen merken; liefert den Namen.
static func _image(pictures: Dictionary, name: String, texture: Texture2D, region: Rect2) -> String:
	pictures[name] = [texture, region]
	return name
