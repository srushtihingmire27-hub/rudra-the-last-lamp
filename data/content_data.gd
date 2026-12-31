class_name ContentData
extends RefCounted
## All authored story data for RUDRA — Case 07: The Last Lamp.
## Resources are plain dictionaries here so the whole episode can be
## edited in one place; ContentDB exposes read-only accessors.

const CASE_TITLE := "CASE 07 — NILAYA SANDS"
const EPISODE_TITLE := "THE LAST LAMP"

const CLUES := {
	"ashwin_testimony": {
		"title": "Ashwin's Account", "category": "Testimony", "optional": false, "hidden": false,
		"summary": "The lights turn on by themselves. Locked doors stand open. A woman hums outside the bathroom.",
		"details": "Ashwin says the disturbances began three nights ago, always after midnight. He is trying to sound like a lawyer, but he keeps looking at the staff-room door.\n\n\"The lights turn on by themselves. Doors I locked are open in the morning. And two nights ago I heard a woman humming outside the bathroom. Kishore says he saw her. I don't know what I saw.\"",
		"timeline": "Tonight — Ashwin calls Rudra to Nilaya Sands.", "order": 70,
	},
	"kishore_testimony": {
		"title": "Kishore's Account", "category": "Testimony", "optional": false, "hidden": false,
		"summary": "He heard a girl crying behind the staff-room door. His phone rang from his own number.",
		"details": "Kishore has not slept in two days. He keeps his phone face-down on the table, as if it might look back.\n\n\"I heard a girl crying behind the staff-room door. I put my ear to it. Then my phone rang. It was my own number. She said, 'You laughed.' I didn't laugh. I mean — I did. Once. In the group.\"",
		"timeline": "Tonight — Kishore hears Amrutha crying behind the sealed staff-room door.", "order": 71,
	},
	"praveen_testimony": {
		"title": "Praveen's Account", "category": "Testimony", "optional": false, "hidden": false,
		"summary": "His recorder captured a second voice under the static. His camera caught a figure in the corridor.",
		"details": "Praveen is the calmest of the three, which makes him the most frightened. He has set up a recorder in his room and a camera on a tripod in the lobby.\n\n\"There is a second voice under the static. A girl. She keeps saying, 'You said you would stay.' I have not slept in this building for four years. None of us have, really.\"",
		"timeline": "Tonight — Praveen records two voices in an empty corridor.", "order": 72,
	},
	"guest_register": {
		"title": "Reception Register", "category": "Document", "optional": false, "hidden": false,
		"summary": "One entry is not a guest: 'A. Parandhamaiah — staff'. Below it, in different ink: 'She never checked out.'",
		"details": "The register is open on the reception desk. Most pages are blank. One line near the back is not a guest booking.\n\nROOM 4 — A. PARANDHAMAIAH — NIGHT STAFF\n\nBelow it, in a different hand and a different ink:\n\nShe never checked out.\n\nThe page number has been scratched out and rewritten three times.",
		"timeline": "Four years ago — an old staff name is entered in the guest register.", "order": 12,
	},
	"bathroom_note": {
		"title": "Note Taped to the Mirror", "category": "Document", "optional": false, "hidden": false,
		"summary": "'I covered the mirror so she wouldn't have to look at herself. If you care at all, leave it covered. — P.'",
		"details": "The note is handwritten on resort stationery and taped beside a mirror covered with a thick grey cloth.\n\n\"I covered the mirror so she wouldn't have to look at herself. If you care at all, leave it covered.\n— P.\"\n\nThe cloth is cold, even through the paper. Something behind it is not hanging straight.",
		"timeline": "Tonight — Praveen covers the bathroom mirror.", "order": 73,
	},
	"silver_hairpin": {
		"title": "Silver Hairpin", "category": "Object", "optional": false, "hidden": false,
		"summary": "A hairpin with a tiny brass lamp charm. Engraved: 'For my little lawyer.'",
		"details": "A silver hairpin lies in the dark water at the bottom of the bathtub. The water is cold enough to ache. The pin has a small brass lamp charm soldered to one end.\n\nEngraved on the back: For my little lawyer.\n\nWhen you lift it out, the water in the tub stops moving before your hand does.",
		"timeline": "Childhood — Appa gives Amrutha a hairpin with a tiny lamp charm.", "order": 5,
	},
	"evp_recording": {
		"title": "Praveen's Voice Recorder", "category": "Recording", "optional": false, "hidden": false,
		"summary": "Under the static: 'You said you would stay.' Then a second voice: 'I only wanted them to see.'",
		"details": "A digital recorder from Praveen's desk. The file is only eleven seconds long.\n\nPraveen: \"Testing. Testing. It's twelve-oh-nine.\"\n\nStatic.\n\nGirl's voice, thin and tired: \"You said you would stay.\"\n\nSecond voice, lower, almost bored: \"I only wanted them to see.\"\n\nThe recorder clicks off before you can stop it.",
		"timeline": "Tonight — the recorder catches Amrutha and another voice.", "order": 74,
	},
	"camera_photo": {
		"title": "Camera Still — 01:07 AM", "category": "Photograph", "optional": false, "hidden": false,
		"summary": "A long-haired figure at the end of the corridor. The timestamp is four years old.",
		"details": "The camera on Praveen's desk holds one photograph.\n\nA narrow corridor. A figure in a pale dress at the far end, face turned to the wall, one hand resting flat against it. Long black hair. A silver pin catches the camera's flash.\n\nIn the file information, the timestamp reads 01:07 AM — four years ago tonight.",
		"timeline": "Tonight — a camera captures a figure the timestamp says has been dead for four years.", "order": 75,
	},
	"lamp_lesson": {
		"title": "Memory: A Lamp in the Dark", "category": "Memory", "optional": false, "hidden": false,
		"summary": "'A lamp does not stop being a lamp because someone calls it dark. It only stops when it stops burning for itself.'",
		"details": "Appa's voice, warm as the brass lamp on the table:\n\n\"A lamp does not stop being a lamp because someone calls it dark. It only stops when it stops burning for itself. Do you understand, Ammu?\"\n\nYoung Amrutha, ink on her fingers: \"It just keeps burning until morning.\"\n\n\"Until morning. Whatever they take from you, they cannot take what you do with it.\"",
		"timeline": "", "order": 0,
	},
	"kiran_jealousy": {
		"title": "Kiran's Jealousy", "category": "Testimony", "optional": false, "hidden": false,
		"summary": "Kiran watched Nandu watch Amrutha. In the margin of her case notes: 'Why is it always her?'",
		"details": "Nandu talks about Amrutha as though she is the only other person in the room. Across the corridor, Kiran's pen has stopped moving.\n\nHer case notes are open on the desk. In the margin, pressed so hard the paper has torn: \"Why is it always her?\"\n\nWhen she sees you looking, Kiran smiles. \"She's brilliant, isn't she? We're all so lucky to have her.\"",
		"timeline": "College — Kiran's jealousy of Amrutha grows around Nandu.", "order": 20,
	},
	"kiran_recording": {
		"title": "The Phone at the Door", "category": "Testimony", "optional": false, "hidden": false,
		"summary": "A phone lens catches the light in the classroom doorway. Kiran's bracelet is on the wrist holding it.",
		"details": "You remember the classroom doorway opening a finger's width. A phone lens catches the light from the corridor. The red thread bracelet on the wrist is Kiran's — she never takes it off.\n\nShe was recording before Amrutha began to cry. She was recording before Nandu put his coat around her shoulders.\n\nNow Kiran's message sits on the wall, printed with everyone else's: \"I only sent it so you'd all see what she's really like. It's not my fault she can't take a joke.\"",
		"timeline": "College fest — Kiran secretly records Amrutha in the classroom.", "order": 30,
	},
	"kiran_message": {
		"title": "Class Group Message", "category": "Document", "optional": false, "hidden": false,
		"summary": "Kiran: 'I only sent it so you'd all see what she's really like. It's not my fault she can't take a joke.'",
		"details": "A printed screenshot is pinned to the college corridor wall. The group name is blurred. The sender is not.\n\nKIRAN: People are saying I filmed her. I only sent it so you'd all see what she's really like. It's not my fault she can't take a joke.\n\nSomeone has drawn a laughing face beside it. Someone else has underlined 'joke' three times.",
		"timeline": "College — the private recording spreads through the class group; Kiran calls it a joke.", "order": 35,
	},
	"grievance_dismissed": {
		"title": "Dismissed Grievance", "category": "Document", "optional": false, "hidden": false,
		"summary": "'No explicit content. No policy violation. Advised to avoid attention.'",
		"details": "A copy of Amrutha's written complaint to Nilaya Law College, with the office's reply typed beneath it.\n\nCOMPLAINT: The video was recorded and shared without my consent. I am asking for an inquiry.\n\nREPLY: The clip contains no explicit content and no policy violation can be established. The student is advised to avoid drawing further attention to herself.\n\nSigned: Student Welfare Office.\n\nSomeone has underlined 'further' in red pen.",
		"timeline": "College — Amrutha's grievance is dismissed: 'No explicit content. No policy violation.'", "order": 40,
	},
	"kiran_voice_note": {
		"title": "Kiran's Voice Note", "category": "Recording", "optional": false, "hidden": false,
		"summary": "Kiran threatens to spread a new rumour if Amrutha reports her: 'You of all people should know what a ruined reputation looks like.'",
		"details": "Recovered from the old office phone in the staff room. A voice message sent to Amrutha's number four years ago.\n\nKIRAN: \"Delete it. If you tell the dean it was me, I'll tell everyone you threw yourself at Nandu. You of all people should know what a ruined reputation looks like.\"\n\nThe message ends. A second later, a notification chimes: MESSAGE DELIVERED.",
		"timeline": "Four years ago — Kiran threatens Amrutha to keep her silent.", "order": 45,
	},
	"kiran_legal_notice": {
		"title": "Cease-and-Desist Letter", "category": "Document", "optional": false, "hidden": false,
		"summary": "Kiran's firm orders Nilaya Sands to seal the staff room and remove the 'deceased employee's family' belongings.",
		"details": "A letter on the letterhead of a reputable firm, dated three days ago.\n\nTo the management of Nilaya Sands: You are instructed to seal the staff quarters and remove all personal effects belonging to the family of the deceased employee, to prevent nuisance publicity. Any contact from the deceased's family or their representatives will be treated as harassment.\n\nSigned: K. R., Advocate.\n\nKiran did not come here to help. She came to make sure the room stayed shut.",
		"timeline": "Three days ago — Kiran orders the staff room sealed.", "order": 50,
	},
	"kiran_confession": {
		"title": "Kiran's Confession", "category": "Testimony", "optional": false, "hidden": false,
		"summary": "Kiran admits she recorded Amrutha, shared the video and threatened her. 'I didn't think she would actually do it.'",
		"details": "In the dining room, with her voice shaking for the first time, Kiran admits it.\n\n\"I recorded her. I sent it to six people. I told her to delete it, and I threatened her. I didn't think she would actually do it. I was nineteen. She was supposed to get angry, not — not that.\"\n\nShe reaches for her glass. \"I became a lawyer because of her. Doesn't that count for something?\"",
		"timeline": "Tonight, 2:41 AM — Kiran confesses to recording, sharing and threatening Amrutha.", "order": 60,
	},
	"ashwin_notes": {
		"title": "Ashwin's Research Notes", "category": "Document", "optional": true, "hidden": false,
		"summary": "Four years ago three witness statements went missing. Ashwin has been trying to find them ever since.",
		"details": "A folder on the desk in Ashwin's room, thick with printouts and highlighted passages.\n\nFour years ago, students Ashwin, Kishore and Praveen were asked to give statements about the recording. All three statements were misplaced. No inquiry was ever held.\n\nIn the margin, in Ashwin's handwriting: 'We didn't make the video. We just let it travel. Is that why she's here?'",
		"timeline": "Four years ago — three witness statements go missing.", "order": 65,
	},
	"pool_notice": {
		"title": "Pool Safety Notice", "category": "Document", "optional": true, "hidden": false,
		"summary": "'DANGER — ROTTEN COVER. Do not step on the pool cover. Use the skimmer pole on the deck.'",
		"details": "Laminated and cracked by salt, fixed beside the pool gate.\n\nDANGER — ROTTEN COVER\nDo not step onto the pool cover. It will not hold a child's weight.\nUse the skimmer pole on the deck to retrieve anything from the water.\n\nBelow, in marker: 'Please. I'm sorry. — K'",
		"timeline": "", "order": 0,
	},
	"kishore_phone": {
		"title": "Kishore's Drowned Phone", "category": "Recording", "optional": true, "hidden": false,
		"summary": "A video message: 'I forwarded it. I know I did. I was nineteen and everyone was laughing and I'm sorry.'",
		"details": "Recovered with the skimmer pole. The screen is cracked but the battery still holds.\n\nA video message addressed to Amrutha's old number. Kishore, bloated with tears:\n\n\"I forwarded it. I know I did. I was nineteen and everyone was laughing and I'm sorry. I'm sorry. I've been sorry for four years.\"\n\nThe phone buzzes once in your hand. One new voicemail. It is only the sound of the sea.",
		"timeline": "", "order": 0,
	},
	"kiran_note": {
		"title": "Kiran's Margin Note", "category": "Document", "optional": true, "hidden": true,
		"summary": "'Why is it always her? What does she have that I don't?' — K.",
		"details": "A private page tucked inside Kiran's moot-court notebook, folded twice.\n\n\"Why is it always her? What does she have that I don't? Nandu looks at her like she invented daylight. Everyone says how brave she is, how good. They don't see her. They see a lamp. I am standing right here in the dark.\"\n\nSigned only: K.",
		"timeline": "", "order": 0,
	},
	"nandu_unsent_letter": {
		"title": "Nandu's Unsent Letter", "category": "Document", "optional": true, "hidden": true,
		"summary": "Nandu chose Amrutha. He was going to tell her the day after the fest.",
		"details": "A folded letter in the pocket of Nandu's coat, never sent.\n\n\"Amrutha, I don't know how to say this while everyone is watching. I chose you. I was going to tell you the day after the fest. If you still want to be a lawyer, I'll be in the front row. If you don't, I'll bring the tea anyway. — N.\"\n\nOn the back, a line he never wrote: 'I'm sorry I was late.'",
		"timeline": "", "order": 0,
	},
	"father_last_letter": {
		"title": "Parandhamaiah's Last Letter", "category": "Document", "optional": true, "hidden": true,
		"summary": "'If the world is loud, be the small steady lamp. Whatever they take from you, they cannot take what you do with it.'",
		"details": "A letter in Appa's careful, schoolteacher hand, addressed to Amrutha.\n\n\"My Ammu,\nIf the world is loud, be the small steady lamp. A lamp does not argue with the dark. It just keeps burning until morning.\nWhatever they take from you, they cannot take what you do with it. You are not what they say. You are what you do next.\nCome home when you can. I will leave the light on.\n— Appa\"\n\nThe envelope is sealed. It was never opened.",
		"timeline": "", "order": 0,
	},
	# ---- The Red File: Amrutha's five cards for anyone facing what she faced.
	"red_file": {
		"title": "The Red File", "category": "Document", "optional": false, "hidden": false,
		"summary": "Amrutha's red folder for anyone facing what she did: five cards, five things to do. Her father hid one card in every room where someone stayed silent. The Find Help page in your notebook keeps all five steps.",
		"details": "A red folder on the staff table. On the cover, in a law student's careful hand:\n\nTHE RED FILE — for anyone who is going through what I went through.\n\n\"If someone shares your picture or video without your consent, don't disappear quietly like I did. There are five things you can do. I wrote them down for the juniors at the legal-aid cell.\"\n\nThe five cards are missing from their slits. Beneath them, in a schoolteacher's hand: 'I put one card in every room where someone stayed silent. Let them read what she wrote. — P.'\n\nOpen your notebook (Tab) and choose FIND HELP: all five steps and the helplines stay there in one place, whether or not you find every card.",
		"timeline": "Four years ago — Amrutha writes a Red File: five things to do when a picture or video is shared without consent.", "order": 42,
	},
	"red_card_keep": {
		"title": "Red Card 1 — Keep the Proof", "category": "Document", "optional": true, "hidden": false,
		"summary": "Don't delete it. Screenshot the post, profile, URL, time and messages. Don't edit the pictures. Save copies in two places.",
		"details": "RED FILE · CARD 1 OF 5 — KEEP THE PROOF\n\n\"Don't delete the post, the chat or the video. Screenshot everything: the post, the profile, the URL, the date and time, the messages.\n\nDon't edit the pictures. Save copies in two places. Give the originals to the police — not to the person who shared them.\"\n\nFound on Ashwin's desk, in a room where four years of notes were kept in a drawer.",
		"timeline": "", "order": 0,
	},
	"red_card_report": {
		"title": "Red Card 2 — Report It", "category": "Document", "optional": true, "hidden": false,
		"summary": "Report the post in the app and block the account. Then report it to the police: cybercrime.gov.in or 1930. You can report anonymously.",
		"details": "RED FILE · CARD 2 OF 5 — REPORT IT\n\n\"Report the post in the app and block the account. Then report it to the police. In India: cybercrime.gov.in or the national cyber crime helpline 1930.\n\nYou do not need money, a lawyer or your college's permission to report. You can report anonymously. If you are in danger right now, call 112. Women's helpline: 181. Childline (under 18): 1098.\"\n\nFound beside Praveen's recorder. On the back, in his hand: 'I kept the recorder running. I never thought to press send.'",
		"timeline": "", "order": 0,
	},
	"red_card_trust": {
		"title": "Red Card 3 — Tell Someone You Trust", "category": "Document", "optional": true, "hidden": false,
		"summary": "Tell a friend, parent, teacher, counsellor or warden. Telling is not weakness. The shame belongs to whoever shared it.",
		"details": "RED FILE · CARD 3 OF 5 — TELL SOMEONE YOU TRUST\n\n\"Tell a friend, a parent, a teacher, a counsellor or a warden. Ask them to stay with you while you report, and to keep a copy of your evidence.\n\nTelling is not weakness. The shame belongs to the person who shared it, not to you.\"\n\nFound on Kishore's dresser. On the back, in his hand: 'I saw the card. I put it down. Four years I've been sorry in an empty room.'",
		"timeline": "", "order": 0,
	},
	"red_card_never_pay": {
		"title": "Red Card 4 — Don't Pay. Don't Meet. Don't Reply Alone.", "category": "Document", "optional": true, "hidden": false,
		"summary": "If someone threatens to share more unless you pay, meet them or keep quiet: screenshot the threats, stop replying, report the account, call the police.",
		"details": "RED FILE · CARD 4 OF 5 — DON'T PAY. DON'T MEET. DON'T REPLY ALONE.\n\n\"If someone threatens to share more unless you pay, meet them or keep quiet: screenshot the threats, stop replying, report the account, and call the police.\n\nPaying or sending more rarely ends it. Never meet a blackmailer alone. You are allowed to ask for help.\"\n\nFound beside the old office phone, under Kiran's voice message. The card was always the answer to it.",
		"timeline": "", "order": 0,
	},
	"red_card_stop_spread": {
		"title": "Red Card 5 — Stop It Spreading", "category": "Document", "optional": true, "hidden": false,
		"summary": "StopNCII.org (18+) and Take It Down (under 18) can stop intimate images spreading. Sharing a private picture or video without consent can be a crime in India. Free legal aid: 15100.",
		"details": "RED FILE · CARD 5 OF 5 — STOP IT SPREADING — AND GET HELP\n\n\"You are not 'ruined'. You still have rights. In India, recording or sharing someone's private picture or video without their consent can be a crime (under the Information Technology Act and the Bharatiya Nyaya Sanhita), and colleges have a duty to act on complaints.\n\nFor intimate images: StopNCII.org (18 and over) and Take It Down (under 18) create a digital fingerprint on your own device so participating apps and websites can block reposts. The picture never leaves your phone.\n\nFree legal aid: NALSA helpline 15100. Free mental-health support: Tele-MANAS 14416. Women's helpline 181. Childline 1098 (under 18).\"\n\nFound under the brass lamp on reception, where her father worked.",
		"timeline": "", "order": 0,
	},
}

## Red File cards, in order. Game marks the file complete when all are owned.
const RED_CARD_IDS := ["red_card_keep", "red_card_report", "red_card_trust", "red_card_never_pay", "red_card_stop_spread"]

## Notebook → "Find Help" page. Shown to every player regardless of clues.
## General information only — not legal advice.
const HELP_INTRO := "If someone shares, records or threatens to share your picture or video without your consent — you are not what they say. You are what you do next."
const HELP_STEPS := [
	{
		"title": "1 · Keep the proof",
		"text": "Don't delete the post, chat or video. Screenshot the post, the profile, the URL and the date and time, and every message. Don't edit the pictures. Save copies in two places. Give the originals to the police — not to the person who shared them.",
	},
	{
		"title": "2 · Report it — in the app and to the police",
		"text": "Use the platform's report button and block the account. Then report it to the police. You do not need money, a lawyer or your college's permission to report, and you can report anonymously. In India: cybercrime.gov.in or the national cyber crime helpline 1930.",
	},
	{
		"title": "3 · Tell someone you trust",
		"text": "Tell a friend, a parent, a teacher, a counsellor or a warden. Ask them to stay with you while you report and to keep a copy of your evidence. Telling is not weakness. The shame belongs to the person who shared it, not to you.",
	},
	{
		"title": "4 · Don't pay. Don't meet them alone. Don't reply alone.",
		"text": "If someone threatens to share more unless you pay, meet them or keep quiet: screenshot the threats, stop replying, report the account, and call the police. Paying or sending more rarely ends it. Never meet a blackmailer alone.",
	},
	{
		"title": "5 · Stop it spreading — and get help",
		"text": "You are not 'ruined'. You still have rights. In India, recording or sharing someone's private picture or video without their consent can be a crime (under the Information Technology Act and the Bharatiya Nyaya Sanhita), and colleges have a duty to act on complaints.\n\nFor intimate images: StopNCII.org (18 and over) and Take It Down at takeitdown.ncmec.org (under 18) create a digital fingerprint on your own device so participating apps and websites can block reposts — the picture never leaves your phone.\n\nFree legal aid: NALSA helpline 15100. Free mental-health support: Tele-MANAS 14416.",
	},
]
const HELP_NUMBERS := [
	{"label": "Emergency — police, fire, ambulance", "value": "112"},
	{"label": "National cyber crime helpline (India)", "value": "1930"},
	{"label": "Report cyber crime online", "value": "cybercrime.gov.in"},
	{"label": "Women's helpline", "value": "181"},
	{"label": "Childline (under 18)", "value": "1098"},
	{"label": "Free legal aid (National Legal Services Authority)", "value": "15100"},
	{"label": "Mental-health support (Tele-MANAS)", "value": "14416"},
]
const HELP_BYSTANDERS := "If someone you know is targeted: don't forward the picture or video. Don't laugh, react or ask for the link. Tell the person you believe them, help them save evidence, and help them report. If you are a student, your college has an Internal Complaints Committee (ICC) for sexual-harassment complaints and a student grievance cell for others. Staying silent makes you part of the audience."
const HELP_NOTE := "General information, not legal advice. Helplines and laws change — check official websites. Outside India, call your local emergency number and use the platform's reporting tools."

const CHARACTERS := {
	"rudra": {
		"name": "Rudra", "role": "Mentalist & Investigator",
		"bio": "Notices what people tidy away. Works alone. Does not believe in ghosts, which is not the same as not believing what he sees.",
		"reveal": "",
	},
	"ashwin": {
		"name": "Ashwin", "role": "Amrutha's former classmate",
		"bio": "Organised the reunion at Nilaya Sands. Called Rudra. Says he stayed silent four years ago; says he has been trying to find the missing witness statements ever since.",
		"reveal": "",
	},
	"kishore": {
		"name": "Kishore", "role": "Amrutha's former classmate",
		"bio": "Has not slept in two days. Forwarded the recording when he was nineteen. Says he heard a girl crying behind the staff-room door.",
		"reveal": "",
	},
	"praveen": {
		"name": "Praveen", "role": "Amrutha's former classmate",
		"bio": "Kept the recorder running. Kept the camera on its tripod. Kept the key to the staff room in his pocket until Rudra asked for it.",
		"reveal": "",
	},
	"amrutha": {
		"name": "Amrutha Parandhamaiah", "role": "The girl behind the haunting",
		"bio": "Wanted to become a lawyer. Loved her father, a night clerk at Nilaya Sands. Died four years ago after a private recording was shared without her consent.",
		"reveal": "reveal_amrutha",
	},
	"parandhamaiah": {
		"name": "Parandhamaiah", "role": "Amrutha's father",
		"bio": "Worked nights at Nilaya Sands for twenty-two years so his daughter could study law. Taught her that a lamp is still a lamp when the dark calls it something else.",
		"reveal": "reveal_amrutha",
	},
	"kiran": {
		"name": "Kiran", "role": "Amrutha's closest friend. Advocate.",
		"bio": "Arrived at Nilaya Sands at 2:14 AM after Ashwin called her. Says she came to help. Four years ago, she is the one holding the phone at the classroom door.",
		"reveal": "kiran_arrived",
	},
	"nandu": {
		"name": "Nandu", "role": "Amrutha's friend and classmate",
		"bio": "Kiran loved him. He looked at Amrutha as though she were the only other person in the room. He chose her. He was going to tell her the day after the fest.",
		"reveal": "reveal_nandu",
	},
}

const MEMORIES := {
	"memory_childhood": {
		"title": "The Lamp", "kicker": "MEMORY I", "time": "Nilaya Sands staff quarters — fifteen years ago",
		"optional": false, "objective": "Remember the evening Appa taught you what a lamp is for.",
		"rewards": {"clues": ["lamp_lesson"], "flags": {"memory_childhood": true, "reveal_amrutha": true}, "lesson": "lamp"},
	},
	"memory_college": {
		"title": "The Moot Court", "kicker": "MEMORY II", "time": "Nilaya Law College — four years ago",
		"optional": false, "objective": "Find Nandu and Kiran before the final round. Practise Appa's closing line.",
		"rewards": {"clues": ["kiran_jealousy"], "flags": {"memory_college": true, "reveal_nandu": true}, "lesson": "law"},
	},
	"memory_betrayal": {
		"title": "The Recording", "kicker": "MEMORY III", "time": "Nilaya Law College — the night of the fest",
		"optional": false, "objective": "Remember what happened after the classroom. Find who held the phone.",
		"rewards": {"clues": ["kiran_recording", "kiran_message", "grievance_dismissed"], "flags": {"memory_betrayal": true}, "lesson": ""},
	},
	"memory_last_letter": {
		"title": "The Last Letter", "kicker": "OPTIONAL MEMORY", "time": "The shore behind Nilaya Sands — a memory that never happened",
		"optional": true, "objective": "Read what Appa wrote. Let him finish saying it.",
		"rewards": {"clues": ["father_last_letter"], "flags": {"memory_last_letter": true}, "lesson": "letter"},
	},
}

const DEDUCTIONS := {
	"ded_motive": {
		"title": "Why Kiran Hated Her", "order": 1,
		"requires_clues": ["kiran_jealousy", "kiran_message"],
		"candidate_clues": ["kiran_jealousy", "kiran_message", "kiran_voice_note", "evp_recording", "grievance_dismissed"],
		"premises": ["kiran_jealousy", "kiran_message"],
		"options": {
			"motive_kiran": "Kiran resented Amrutha because Nandu cared for her, and turned that jealousy into a public humiliation.",
			"motive_nandu": "Nandu recorded the video to embarrass Amrutha, and Kiran helped him hide it.",
			"motive_college": "The college authorities recorded Amrutha to punish her for complaining.",
			"motive_amrutha": "Amrutha invented the story to gain sympathy and attention.",
		},
		"correct": "motive_kiran",
		"success_flag": "ded_motive",
		"success_text": "Kiran's jealousy gave her a reason. Her own message shows she felt no remorse.",
		"wrong_text": "The evidence does not support that. Look at what Nandu meant to Kiran, and at what Kiran herself wrote.",
	},
	"ded_recording": {
		"title": "Who Recorded and Shared It", "order": 2,
		"requires_clues": ["kiran_recording", "kiran_message", "kiran_voice_note"],
		"candidate_clues": ["kiran_recording", "kiran_message", "kiran_voice_note", "grievance_dismissed", "guest_register", "camera_photo"],
		"premises": ["kiran_recording", "kiran_message", "kiran_voice_note"],
		"options": {
			"rec_nandu": "Nandu recorded the video, and Kiran helped him hide it.",
			"rec_kiran": "Kiran recorded Amrutha without consent, shared the recording, and threatened her to keep quiet.",
			"rec_both": "Amrutha agreed to the recording, and Kiran only forwarded it later.",
			"rec_unknown": "A stranger at the college recorded Amrutha; Kiran only repeated a rumour.",
		},
		"correct": "rec_kiran",
		"success_flag": "ded_recording",
		"success_text": "The phone at the door, the message, the voice note: only one story fits all three. Kiran recorded it, shared it, and silenced her.",
		"wrong_text": "Those pieces do not fit together. Who is holding the phone? Who calls it a joke? Who threatens her to stay silent?",
	},
}

# Tokens understood by Game.requirements_met():
#   flag:name | clue:id | deduction:id | memory:id | lesson:name | optional_all | secret_all
const DEATHS := {
	"death_mirror": {
		"title": "Behind the Cloth",
		"cause": "You pulled the covering from the mirror before you understood what it held. For a moment, Amrutha had to look at the face everyone had laughed at. She made sure you did not look away again.",
		"hint": "The note taped beside the cloth was a warning, not decoration. Read what people leave behind before you disturb what they covered.",
		"hint_clue": "bathroom_note",
		"chapter": 2, "spawn": "lobby",
	},
	"death_pool": {
		"title": "The Cover Gives Way",
		"cause": "You stepped onto the rotten pool cover to reach the phone. The black water closed over you before the deck lights could blink. The notice by the gate said the cover would not hold a child. It did not hold you.",
		"hint": "The pool notice was not decoration. The skimmer pole on the deck reaches what the water keeps. Read warnings before you trust a surface.",
		"hint_clue": "pool_notice",
		"chapter": 2, "spawn": "lobby",
	},
	"death_final_force": {
		"title": "A Lamp Does Not Fight the Dark",
		"cause": "You raised the flashlight like a weapon and commanded her to leave. Amrutha had been commanded enough. The light went out in your hand, and then so did you.",
		"hint": "You cannot fight a memory. Her father taught her what a lamp does in the dark. Remember his lesson before you answer her.",
		"hint_clue": "lamp_lesson",
		"chapter": 6, "spawn": "lobby",
	},
}

const ENDINGS := {
	"ending_secret": {
		"priority": 100, "type": "SECRET ENDING", "title": "The Last Lamp",
		"subtitle": "Every memory remembered. Every red card read. Every hidden thing returned.",
		"requires": [
			"flag:kiran_confessed", "flag:named_kiran", "flag:calmed_amrutha", "flag:remembered_dream",
			"flag:chose_letter", "deduction:ded_recording", "deduction:ded_motive",
			"memory:memory_childhood", "memory:memory_college", "memory:memory_betrayal", "memory:memory_last_letter",
			"clue:lamp_lesson", "clue:father_last_letter", "clue:kiran_note", "clue:nandu_unsent_letter",
			"clue:ashwin_notes", "clue:kishore_phone", "clue:pool_notice", "clue:red_file",
			"clue:red_card_keep", "clue:red_card_report", "clue:red_card_trust", "clue:red_card_never_pay",
			"clue:red_card_stop_spread",
		],
		"body": [
			"You take Nandu's unsent letter from your pocket and read it aloud. 'I chose you. I was going to tell you the day after the fest.'",
			"Amrutha's hand loosens. The red marks around Kiran's throat fade like breath on glass. Kiran slides to the floor, sobbing.",
			"You tell Amrutha the rest: that Appa's last letter was never opened; that he left the light on; that being a lawyer was never about winning, it was about making sure the dark did not get the final word.",
			"The figure in the pale dress kneels beside the old brass lamp on the reception desk. For one breath she is not a ghost. She is a tired girl with ink on her fingers, and her father is waiting at the edge of the lamplight with his hand held out.",
			"'Tell them I wanted to be a lamp,' she says. 'Not a fire.'",
			"Before you leave, you take the Red File from the staff table and fold it into your coat. In the morning it goes to the police with the hairpin and the letter — and a copy goes to every college legal-aid cell you can find. Five cards, five steps: keep the proof; report it; tell someone; don't pay or meet them alone; stop it spreading, and know that help is free. Amrutha never got to use them. Someone else will.",
			"The lamp goes out. Dawn comes in through the lobby windows. Kiran's confession is still recording on your phone. On the desk, where the cold has been, there is a silver hairpin with a tiny brass lamp charm. You leave it with the police, along with the letter, and you make sure the scholarship they announce carries her name.",
		],
	},
	"ending_true": {
		"priority": 80, "type": "TRUE ENDING", "title": "What the Sea Remembers",
		"subtitle": "The truth, spoken with kindness, is enough.",
		"requires": [
			"flag:kiran_confessed", "flag:named_kiran", "flag:calmed_amrutha", "flag:remembered_dream",
			"deduction:ded_recording", "memory:memory_childhood", "memory:memory_college", "memory:memory_betrayal",
			"clue:lamp_lesson",
		],
		"body": [
			"You do not tell Amrutha to stop. You tell her what you remember: a brass lamp on a table, a girl with ink on her fingers, a father who said a lamp does not stop being a lamp because someone calls it dark.",
			"Her hand loosens. Kiran falls back against the dining chair, gasping. The lights steady. The sea, which has been silent all night, begins to move again beyond the windows.",
			"Amrutha looks at Kiran for a long time. 'I wanted to be a lawyer,' she says. 'I wanted to make sure no one could do what you did and call it nothing.' She does not touch her again.",
			"Kiran whispers that she is sorry. The words do not undo four years. But they are recorded, now, and in the morning they will be read aloud in a courtroom where nobody can call it a joke.",
			"The figure in the pale dress is gone before the first grey light reaches the reception desk. The silence she leaves behind is not empty. It is the silence of a room after someone has finally stopped crying.",
			"Nilaya Sands is quiet. You sit on the steps until sunrise with the sea in front of you and the hairpin in your pocket, and you write one line in your notebook: 'She was here. She wanted to be a lawyer. She was loved.'",
		],
	},
	"ending_bad_cannot_stop": {
		"priority": 40, "type": "BAD ENDING", "title": "The Fire Takes the House",
		"subtitle": "You reached the truth, but not the girl.",
		"requires": ["flag:bad_cannot_stop"],
		"body": [
			"Amrutha's fingers close around the darkness at Kiran's throat. You know the facts. You know who recorded the video, who shared it, who called it a joke. Facts are not a lamp.",
			"You do not remember — or you do not say — the thing that would reach her. The thing her father taught her. Without it, your voice is only noise in a room already full of noise.",
			"Kiran's chair scrapes once against the floor and is still. The lamps burst one after another down the corridor. Somewhere behind you, Ashwin is shouting your name from very far away.",
			"When the lights come back, Kiran is on the floor and Amrutha is standing where you are. The police will find only your footprints leading into the dining room. In the morning, the sea will be very calm.",
			"The truth was not enough. She needed someone to remember who she was before she became what they made of her.",
		],
	},
	"ending_bad_wrong_person": {
		"priority": 35, "type": "BAD ENDING", "title": "The Wrong Name",
		"subtitle": "A name spoken without proof is just another thing thrown at her.",
		"requires": ["flag:bad_wrong_person"],
		"body": [
			"You say the name out loud. It is not the name of the person holding the phone at the classroom door.",
			"Amrutha turns toward your voice. For four years she has heard people explain her death to themselves: she was too sensitive, she overreacted, she brought it on herself. Now someone who was supposed to see clearly has handed her another wrong name.",
			"The room tilts. A chair falls. The lamps flare white and die all at once.",
			"In the morning the police find a tragedy with too many victims and no convincing explanation. Nilaya Sands closes for good. The last thing the old caretaker says before he leaves is that he heard a man arguing with the dark, and the dark winning.",
			"Kiran walks away. The real name is still buried in a file nobody opened.",
		],
	},
	"ending_bad_victim": {
		"priority": 30, "type": "BAD ENDING", "title": "The Quiet Below",
		"subtitle": "You stopped investigating and became evidence.",
		"requires": ["flag:bad_victim"],
		"body": [
			"You lower the light and let her come. Perhaps you think understanding is the same as surrender. Perhaps you are simply tired.",
			"The cold enters through your shoes first, then your wrists, then the space behind your eyes. Your last thought is strangely orderly: a list of clues that should have added up to something else.",
			"In the morning, Ashwin finds your notebook open on the reception desk. Every page is blank except the last, where a sentence has been written in your handwriting: 'She never checked out.'",
			"Nilaya Sands is sold by spring. In the brochure, the dining room is described as 'full of light'.",
		],
	},
}

const MEMORY_NOTE := "Memories are played, not watched. Every object that mattered to Amrutha is a clue to how to reach her at the end."
