extends RefCounted
## Every spoken / narrated line in RUDRA — Case 07: The Last Lamp.
## Each dialogue is { "lines": [[speaker, text], ...] }. An empty speaker is
## narration. Memory scenes and the finale read from here too.

const DIALOGUES := {
	# ---------------------------------------------------------------- Chapter 1
	"intro_crawl": {
		"lines": [
			["", "Nilaya Sands. A seaside resort that closed its books four years ago and never quite closed its doors."],
			["", "Four years ago a law student named Amrutha Parandhamaiah died here. The file says 'no foul play'. The file is thin."],
			["", "Tonight, her old classmate Ashwin called you. He sounded like a man who had stopped sleeping."],
			["", "You are Rudra. You notice what people tidy away."],
			["", "11:42 PM. The gate is open."],
		],
	},
	"ashwin_intro": {
		"lines": [
			["Ashwin", "You actually came. Rudra, right? The mentalist."],
			["Rudra", "You said something was in the building with you."],
			["Ashwin", "Something's been here for four nights. Since we announced the memorial for Amrutha."],
			["Ashwin", "The lights turn on by themselves. Doors I locked are open in the morning. And two nights ago I heard a woman humming outside the bathroom."],
			["Rudra", "Who else is here?"],
			["Ashwin", "Kishore and Praveen. Old classmates. They're in the rooms along the corridor. Nobody's slept."],
			["Ashwin", "Kishore says he saw her. I think they're all hiding something. I would know — I'm hiding something too."],
			["Rudra", "Then stop hiding it. I'll look around."],
			["Ashwin", "Start with the register. And Rudra — the staff room at the end of the corridor is sealed. Leave it sealed."],
		],
	},
	"ashwin_hub": {
		"lines": [
			["Ashwin", "Kishore's in his room. Praveen too. My own notes are on the desk in my room."],
			["Ashwin", "And Rudra — whatever you find, tell me before you tell anyone else."],
		],
	},
	"ashwin_hub_after": {
		"lines": [
			["Ashwin", "You're still here. That's more than the others managed."],
			["Ashwin", "If you find something of hers... be careful what you touch."],
		],
	},
	"inspect_register": {
		"lines": [
			["", "The guest register lies open. Most pages are blank."],
			["", "One entry is not a guest: 'ROOM 4 — A. PARANDHAMAIAH — NIGHT STAFF'."],
			["", "Below it, in different ink: 'She never checked out.'"],
		],
	},

	# ---------------------------------------------------------------- Chapter 2
	"call_ch2": {
		"caller": "Ashwin",
		"lines": [
			["Ashwin", "Rudra? You're inside. Good. Listen — check on the others."],
			["Ashwin", "Kishore hasn't come out of his room. Praveen's been recording the corridor all night."],
			["Ashwin", "And if you hear humming... don't follow it."],
			["Ashwin", "And Rudra — Amrutha used to leave red cards for the juniors at the legal-aid cell. If any are still here... read them. She wrote them for whoever came next."],
		],
	},
	"kishore_talk": {
		"lines": [
			["Kishore", "You're the one Ashwin called? Sit — no. Don't sit. Don't stay in one place too long."],
			["Kishore", "I heard a girl crying behind the staff-room door. I put my ear to it. Then my phone rang."],
			["Rudra", "Who was it?"],
			["Kishore", "My own number. It was my own number, man."],
			["Kishore", "She said, 'You laughed.' I didn't laugh. I mean — I did. Once. In the group."],
			["Kishore", "I've been sorry for four years. I just didn't know where to put it."],
		],
	},
	"inspect_kishore_cold": {
		"lines": [
			["Kishore", "I already told you what I heard. I'm not opening that door again."],
		],
	},
	"praveen_talk": {
		"lines": [
			["Praveen", "Rudra. Ashwin said you'd come. I've been keeping the recorder running since midnight."],
			["Praveen", "There is a second voice under the static. A girl. She keeps saying, 'You said you would stay.'"],
			["Praveen", "And the camera in the lobby caught something in the corridor. I haven't shown Ashwin. He'd want to leave."],
			["Rudra", "What do you think it is?"],
			["Praveen", "I think it's a woman who worked hard and was let down. That's all. I think people are the only ghosts there are."],
			["Praveen", "The recorder and the camera are on the desk behind me. Look if you need to."],
		],
	},
	"inspect_kishore_phone": {
		"lines": [
			["", "You reach out over the black water with the skimmer pole and draw the phone across the cover, inch by inch."],
			["", "It is cracked and swollen, but the battery still holds. A video message is open."],
			["Kishore", "I forwarded it. I know I did. I was nineteen and everyone was laughing and I'm sorry."],
			["Kishore", "I'm sorry. I've been sorry for four years."],
			["", "The phone buzzes in your hand. One new voicemail. It is only the sound of the sea."],
		],
	},
	"inspect_pool_notice": {
		"lines": [
			["", "A laminated notice, cracked by salt: DANGER — ROTTEN COVER."],
			["", "Do not step on the pool cover. It will not hold a child's weight. Use the skimmer pole on the deck."],
			["", "Below it, in marker: 'Please. I'm sorry. — K'"],
		],
	},
	"inspect_ashwin_notes": {
		"lines": [
			["", "A folder thick with printouts and highlighted passages."],
			["", "Four years ago, three students — Ashwin, Kishore and Praveen — gave statements about the recording. All three statements were misplaced."],
			["", "In the margin, in Ashwin's handwriting: 'We didn't make the video. We just let it travel. Is that why she's here?'"],
		],
	},
	"inspect_evp": {
		"lines": [
			["Praveen (recording)", "Testing. Testing. It's twelve-oh-nine."],
			["", "Static."],
			["Girl's voice (recording)", "You said you would stay."],
			["Second voice (recording)", "I only wanted them to see."],
			["", "The recorder clicks off before you can stop it."],
		],
	},
	"inspect_camera_first": {
		"lines": [
			["", "The camera holds a single photograph. A narrow corridor. A figure in a pale dress at the far end, face turned to the wall."],
			["", "Long black hair. A silver pin catches the flash."],
			["", "The file information reads 01:07 AM — four years ago tonight."],
		],
	},
	"inspect_camera_cold": {
		"lines": [
			["", "The same photograph. The figure at the end of the corridor, one hand flat against the wall."],
			["", "You feel you are missing something about this picture."],
		],
	},
	"inspect_bathroom_note": {
		"lines": [
			["", "A note taped beside the covered mirror on resort stationery:"],
			["", "'I covered the mirror so she wouldn't have to look at herself. If you care at all, leave it covered. — P.'"],
			["Rudra", "Praveen covered it. He knows something about this room."],
		],
	},
	"inspect_bathroom_note_again": {
		"lines": [
			["", "The note is exactly as you read it: 'If you care at all, leave it covered. — P.'"],
			["", "The cloth over the mirror is cold, even through the paper."],
		],
	},
	"inspect_hairpin": {
		"lines": [
			["", "Cold water. At the bottom of the bathtub lies a silver hairpin with a tiny brass lamp charm soldered to one end."],
			["", "Engraved on the back: 'For my little lawyer.'"],
			["", "When you lift it out, the water in the tub stops moving before your hand does."],
		],
	},
	"inspect_hairpin_again": {
		"lines": [
			["", "The tub is dry around your feet. The hairpin is safe in your pocket."],
		],
	},

	# ---------------------------------------------------------------- Chapter 3 calls
	"call_ch3": {
		"caller": "Ashwin",
		"lines": [
			["Ashwin", "Rudra... the lights just went out down the corridor. All of them."],
			["Ashwin", "Then the lamp on reception lit itself. The old brass one nobody's touched in four years."],
			["Ashwin", "If she's trying to show you something — let her. Please. Just don't turn your back on it."],
		],
	},
	"inspect_lamp_locked": {
		"lines": [
			["", "An old brass lamp on the reception counter. The bulb is dead — or seems to be."],
			["", "It means nothing to you yet."],
		],
	},

	# ---------------------------------------------------------------- Memory I — The Lamp
	"mem_child_1": {
		"lines": [
			["Appa", "Ammu. You're late. Sit. Your ink is everywhere."],
			["Young Amrutha", "The pen leaked again, Appa."],
			["Appa", "Then we know where the letters come from. Watch the lamp."],
		],
	},
	"mem_child_2": {
		"lines": [
			["Appa", "A lamp does not stop being a lamp because someone calls it dark."],
			["Appa", "It only stops when it stops burning for itself."],
			["Young Amrutha", "It just keeps burning until morning."],
			["Appa", "Until morning. Whatever they take from you, they cannot take what you do with it."],
			["Appa", "Write that down. Not for the exam. For the nights."],
		],
	},
	"mem_child_3": {
		"lines": [
			["", "A small hand reaches for the lamp and turns it down. Ink on her fingers."],
			["Appa", "You'll be a good lawyer, Ammu. The kind that keeps a light on for someone else."],
			["Amrutha", "...I had forgotten his voice."],
		],
	},

	# ---------------------------------------------------------------- Memory II — The Moot Court
	"mem_college_1": {
		"lines": [
			["Nandu", "There she is. Amrutha. You should hear her closing argument — she's better than the professors."],
			["", "Across the room, Kiran's pen has stopped moving."],
			["Kiran", "She's brilliant, isn't she? We're all so lucky to have her."],
			["", "She smiles. It does not reach her eyes."],
		],
	},
	"mem_college_2": {
		"lines": [
			["", "Kiran's case notes lie open. In the margin, pressed so hard the paper has torn: 'Why is it always her?'"],
			["", "A private page is folded twice inside the notebook's flap."],
			["Kiran", "Why is it always her? What does she have that I don't?"],
			["Kiran", "Nandu looks at her like she invented daylight. They don't see her. They see a lamp. I am standing right here in the dark."],
		],
	},
	"mem_college_3": {
		"lines": [
			["", "You stand at the podium. Before the final round there is one line you practised with Appa."],
			["Young Amrutha", "A lamp does not stop being a lamp because someone calls it dark."],
			["Nandu", "Brilliant. Truly. I'll be in the front row for the final."],
			["Nandu", "Amrutha... after the fest. There's something I need to tell you. Tomorrow."],
			["", "He looks at her as though she is the only other person in the room. Kiran hears it too."],
		],
	},

	# ---------------------------------------------------------------- Memory III — The Recording
	"mem_betrayal_1": {
		"lines": [
			["", "The night of the college fest. The corridor lights are low. Music from the quad."],
			["", "The classroom door stands open a finger's width. Inside, someone is crying."],
		],
	},
	"mem_betrayal_2": {
		"lines": [
			["", "A phone lens catches the light from the corridor. A red thread bracelet on the wrist holding it — Kiran's. She never takes it off."],
			["", "She was recording before Amrutha began to cry. She was recording before Nandu put his coat around her shoulders."],
			["Kiran (whisper)", "Let's see what everyone thinks of the brilliant Amrutha."],
		],
	},
	"mem_betrayal_3": {
		"lines": [
			["", "By morning the clip has travelled. A group message is pinned to the wall where everyone can see it."],
			["Kiran (message)", "People are saying I filmed her. I only sent it so you'd all see what she's really like. It's not my fault she can't take a joke."],
			["", "Someone has drawn a laughing face beside it."],
		],
	},
	"mem_betrayal_4": {
		"lines": [
			["", "A copy of Amrutha's written complaint lies on the office desk, typed reply beneath it."],
			["", "COMPLAINT: The video was recorded and shared without my consent. I am asking for an inquiry."],
			["", "REPLY: No policy violation can be established. The student is advised to avoid drawing further attention to herself."],
			["Amrutha", "They told me to disappear quietly. So I did. But I never wanted the lights to go out."],
		],
	},

	# ---------------------------------------------------------------- Chapter 4
	"call_ch4": {
		"caller": "Ashwin",
		"lines": [
			["Ashwin", "Rudra? You're white as a sheet. What did you see?"],
			["Rudra", "The recording. Kiran held the phone."],
			["Ashwin", "I know. God help me, I knew. The staff room lock just fell open on its own. I don't want to go in there."],
			["Ashwin", "Her father's things are in there, Rudra. If she's anywhere in this building, she's in that room."],
		],
	},
	"inspect_photo_locked": {
		"lines": [
			["", "A framed college photograph. A moot-court team, four years younger, smiling in a row."],
			["", "Amrutha holds a trophy. A boy stands too close to her. Kiran smiles at the camera with her hands at her sides."],
		],
	},
	"inspect_voice_note": {
		"lines": [
			["", "An old office phone on the staff-room desk. One voice message is still saved. A contact name: 'KIRAN'."],
			["Kiran (message)", "Delete it. If you tell the dean it was me, I'll tell everyone you threw yourself at Nandu."],
			["Kiran (message)", "You of all people should know what a ruined reputation looks like."],
			["", "The message ends. A second later, a notification chimes: MESSAGE DELIVERED."],
		],
	},
	"inspect_legal_notice": {
		"lines": [
			["", "A letter on the letterhead of a reputable firm, dated three days ago."],
			["", "You are instructed to seal the staff quarters and remove all personal effects belonging to the family of the deceased employee, to prevent nuisance publicity."],
			["", "Signed: K. R., Advocate."],
			["Rudra", "Kiran. She didn't come back to help. She came to make sure this room stayed shut."],
		],
	},
	"inspect_nandu_letter": {
		"lines": [
			["", "An old coat on the staff-room rack. Something folded in the pocket — a letter he never sent."],
			["Nandu (letter)", "Amrutha, I don't know how to say this while everyone is watching. I chose you. I was going to tell you the day after the fest."],
			["Nandu (letter)", "If you still want to be a lawyer, I'll be in the front row. If you don't, I'll bring the tea anyway. — N."],
			["", "On the back, a line he never wrote: 'I'm sorry I was late.'"],
		],
	},
	"inspect_staff_door_locked": {
		"lines": [
			["", "The staff-room door is sealed. A new brass padlock. A lawyer's idea of a locked door."],
		],
	},

	# ---------------------------------------------------------------- The Red File (cards across the resort)
	"red_file": {
		"lines": [
			["", "A red folder lies on the staff table. On the cover, in a law student's careful hand: THE RED FILE — for anyone who is going through what I went through."],
			["Amrutha (cover)", "If someone shares your picture or video without your consent, don't disappear quietly like I did. There are five things you can do. I wrote them down for the juniors at the legal-aid cell."],
			["", "The five cards are missing from their slits. Beneath them, in a schoolteacher's hand: 'I put one card in every room where someone stayed silent. Let them read what she wrote. — P.'"],
			["Rudra", "Five red cards, hidden around Nilaya Sands. Find them. Read them. Your notebook's Find Help page keeps all five steps in one place — Tab."],
		],
	},
	"red_file_again": {
		"lines": [
			["", "THE RED FILE. Five slits, five missing cards. Your notebook's Find Help page holds all five steps: Tab."],
		],
	},
	"red_card_keep": {
		"lines": [
			["", "A red card on Ashwin's desk. Across the top: RED FILE · CARD 1 OF 5 — KEEP THE PROOF."],
			["Amrutha (card)", "Don't delete the post, the chat or the video. Screenshot everything: the post, the profile, the URL, the date and time, the messages."],
			["Amrutha (card)", "Don't edit the pictures. Save copies in two places. Give the originals to the police — not to the person who shared them."],
			["", "It has been sitting here for four years, in a room full of notes nobody filed."],
		],
	},
	"red_card_keep_again": {
		"lines": [
			["", "RED FILE · CARD 1 OF 5 — KEEP THE PROOF. The step is written in your notebook: Tab."],
		],
	},
	"red_card_report": {
		"lines": [
			["", "A red card beside Praveen's recorder: RED FILE · CARD 2 OF 5 — REPORT IT."],
			["Amrutha (card)", "Report the post in the app and block the account. Then report it to the police: cybercrime.gov.in or the national cyber crime helpline 1930."],
			["Amrutha (card)", "You don't need money or a lawyer to report. You can report anonymously. If you are in danger right now, call 112."],
			["", "On the back, in Praveen's hand: 'I kept the recorder running. I never thought to press send.'"],
		],
	},
	"red_card_report_again": {
		"lines": [
			["", "RED FILE · CARD 2 OF 5 — REPORT IT. The step is written in your notebook: Tab."],
		],
	},
	"red_card_trust": {
		"lines": [
			["", "A red card propped against the lamp on Kishore's dresser: RED FILE · CARD 3 OF 5 — TELL SOMEONE YOU TRUST."],
			["Amrutha (card)", "Tell a friend, a parent, a teacher, a counsellor or a warden. Ask them to stay with you while you report, and to keep a copy of your evidence."],
			["Amrutha (card)", "Telling is not weakness. The shame belongs to the person who shared it, not to you."],
			["", "On the back, in Kishore's hand: 'I saw the card. I put it down. Four years I've been sorry in an empty room.'"],
		],
	},
	"red_card_trust_again": {
		"lines": [
			["", "RED FILE · CARD 3 OF 5 — TELL SOMEONE YOU TRUST. The step is written in your notebook: Tab."],
		],
	},
	"red_card_never_pay": {
		"lines": [
			["", "A red card beside the old office phone: RED FILE · CARD 4 OF 5 — DON'T PAY. DON'T MEET. DON'T REPLY ALONE."],
			["Amrutha (card)", "If someone threatens to share more unless you pay, meet them or keep quiet: screenshot the threats, stop replying, report the account, and call the police."],
			["Amrutha (card)", "Paying or sending more rarely ends it. Never meet a blackmailer alone."],
			["", "The message on the phone beside it threatens exactly this. The card was always the answer to it."],
		],
	},
	"red_card_never_pay_again": {
		"lines": [
			["", "RED FILE · CARD 4 OF 5 — DON'T PAY. DON'T MEET. DON'T REPLY ALONE. The step is written in your notebook: Tab."],
		],
	},
	"red_card_stop_spread": {
		"lines": [
			["", "A red card tucked under the brass lamp on reception: RED FILE · CARD 5 OF 5 — STOP IT SPREADING."],
			["Amrutha (card)", "You are not 'ruined'. You still have rights. In India, recording or sharing someone's private picture or video without consent can be a crime, and colleges have a duty to act on complaints."],
			["Amrutha (card)", "For intimate images, StopNCII.org (18+) and Take It Down (under 18) make a digital fingerprint on your own device so apps and websites can block reposts. The picture never leaves your phone."],
			["Amrutha (card)", "Free legal aid: 15100. Free counselling: Tele-MANAS 14416. I only learned this too late for me."],
		],
	},
	"red_card_stop_spread_again": {
		"lines": [
			["", "RED FILE · CARD 5 OF 5 — STOP IT SPREADING. The step is written in your notebook: Tab."],
		],
	},
	"red_cards_all": {
		"lines": [
			["", "Five red cards. For a moment every lamp in Nilaya Sands dips at once, then steadies."],
			["Amrutha (whisper)", "He put one in every room where someone stayed silent. Read them where people can hear."],
			["", "The Red File is complete. Your notebook's Find Help page now holds all five steps — and who to call: Tab."],
		],
	},

	# ---------------------------------------------------------------- Memory IV — The Last Letter
	"mem_letter_1": {
		"lines": [
			["", "The bench behind Nilaya Sands faces the sea. Someone has left a letter on it, sealed, addressed in a careful schoolteacher's hand."],
			["", "To my Ammu."],
		],
	},
	"mem_letter_2": {
		"lines": [
			["Parandhamaiah (letter)", "My Ammu, if the world is loud, be the small steady lamp. A lamp does not argue with the dark. It just keeps burning until morning."],
			["Parandhamaiah (letter)", "Whatever they take from you, they cannot take what you do with it. You are not what they say. You are what you do next."],
			["Parandhamaiah (letter)", "Come home when you can. I will leave the light on. — Appa"],
			["", "The envelope was never opened. The sea moves somewhere below, patient as a held breath."],
		],
	},
	"inspect_shore_bench_done": {
		"lines": [
			["", "You sit on the shore bench. The sea is quiet, as if listening for the next line."],
		],
	},

	# ---------------------------------------------------------------- Chapter 5 — Kiran
	"call_ch5": {
		"caller": "Ashwin",
		"lines": [
			["Ashwin", "Rudra — headlights. Kiran just walked in. Advocate Kiran, with a briefcase and a scarf and no apologies."],
			["Ashwin", "She says she came because I called her. I didn't. I hadn't even told her about tonight."],
			["Ashwin", "She's waiting in the dining room. Be careful. She's better at this than both of us."],
		],
	},
	"kiran_intro": {
		"lines": [
			["Kiran", "So you're the mentalist. Ashwin says you talk to ghosts."],
			["Rudra", "I talk to people. Ghosts are just the ones who stopped being listened to."],
			["Kiran", "Charming. I came because the resort is my client now, and the resort has a nuisance problem. Old superstitions. Grieving family. You understand."],
			["Kiran", "Ask your questions, then leave. I have an early train."],
		],
	},
	"kiran_q_where": {
		"lines": [
			["Rudra", "Where were you the night Amrutha died?"],
			["Kiran", "At home. I heard about it the next morning, like everyone else."],
			["", "She answers a fraction too fast, as if she has said it many times before."],
		],
	},
	"kiran_q_why": {
		"lines": [
			["Rudra", "Why did you come tonight?"],
			["Kiran", "Because the dead are bad for business and the living are worse. Someone has to keep this quiet."],
			["Rudra", "You mean keep it sealed."],
			["Kiran", "I mean keep it dignified."],
		],
	},
	"kiran_evidence_voice": {
		"lines": [
			["Rudra", "I found a voice message on the old office phone. From your number, to hers."],
			["Kiran", "...Anyone can spoof a number. Four years ago I was nineteen and I had a phone. Half the college had my number."],
			["", "She adjusts her scarf. For the first time, she isn't looking at your eyes."],
		],
	},
	"kiran_evidence_legal": {
		"lines": [
			["Rudra", "You had this place's staff room sealed three days before the memorial."],
			["Kiran", "I was protecting a client from a nuisance claim. That is what lawyers do."],
			["Rudra", "You wrote 'remove the deceased employee's family belongings'. Not the resort's property. Hers."],
			["", "Kiran says nothing."],
		],
	},
	"kiran_evidence_deduction": {
		"lines": [
			["Rudra", "You recorded her without consent. You sent it to six people. You threatened her to keep her quiet."],
			["Kiran", "I didn't think she would actually do it."],
			["Kiran", "I recorded her. I sent it. I told her to delete it, and I threatened her. I was nineteen."],
			["Kiran", "She was supposed to get angry, not — not that."],
			["", "She reaches for her glass. Her hand shakes."],
			["Kiran", "I became a lawyer because of her. Doesn't that count for something?"],
		],
	},
	"kiran_after_confession": {
		"lines": [
			["Kiran", "You've got what you wanted. Write it down, or don't. I just need to sit for a minute."],
			["", "Her scarf has slipped. There is a red mark around her throat that you do not remember seeing before."],
		],
	},
	"kiran_hub": {
		"lines": [
			["Kiran", "Still here? Ask, then. Or show me what you've got. I haven't got all night."],
		],
	},
	"inspect_kiran_note": {
		"lines": [
			["", "A private page is folded twice inside Kiran's moot-court notebook."],
			["Kiran (note)", "Why is it always her? What does she have that I don't? Nandu looks at her like she invented daylight."],
			["Kiran (note)", "Everyone says how brave she is, how good. They don't see her. They see a lamp. I am standing right here in the dark."],
			["", "Signed only: K."],
		],
	},
	"call_ch6": {
		"caller": "Ashwin",
		"lines": [
			["Ashwin", "Rudra? The lights in the lobby just went out. All of them. Where are you?"],
			["Rudra", "Dining room. She's here."],
			["Ashwin", "Who — Rudra? Rudra!"],
			["", "The line goes dead. The dining room doors close by themselves."],
		],
	},

	# ---------------------------------------------------------------- Chapter 6 — Confrontation
	"finale_intro": {
		"lines": [
			["", "Every lamp in Nilaya Sands goes out at once."],
			["", "Kiran's chair scrapes back. The air turns cold enough to see your breath."],
			["", "A figure in a pale dress stands at the end of the dining table. Long black hair. A silver pin catches what little light there is."],
			["Kiran", "Who's there? Rudra — what is that? What did you bring in here?"],
			["Amrutha", "You said you would stay."],
		],
	},
	"finale_beat1": {
		"lines": [
			["Amrutha", "You came to see what happened to me. Then say it. What happened?"],
		],
	},
	"finale_b1_kiran": {
		"lines": [
			["Amrutha", "Yes. She held the phone. She laughed. Then she became a lawyer."],
			["", "Kiran has stopped breathing."],
		],
	},
	"finale_b1_kiran_unproven": {
		"lines": [
			["Amrutha", "A name is not proof. You have the pieces — put them together, in your notebook, before you speak my death to my face."],
			["", "She waits. Time feels borrowed."],
		],
	},
	"finale_b1_wrong": {
		"lines": [
			["Amrutha", "So you brought me another wrong name."],
			["Amrutha", "They all had names for me. Too sensitive. Too much. Now you."],
		],
	},
	"finale_beat2": {
		"lines": [
			["Amrutha", "They said it was a joke. They said I was too much. What do you say?"],
		],
	},
	"finale_b2_lamp": {
		"lines": [
			["Amrutha", "A lamp does not stop being a lamp because someone calls it dark."],
			["Amrutha", "He said that? You remember him saying that?"],
			["", "Her hand loosens, a little. Kiran drags in a breath."],
		],
	},
	"finale_b2_truth": {
		"lines": [
			["Amrutha", "It was wrong. It was a crime. Say his lesson. The one he gave you at that table."],
		],
	},
	"finale_b2_force": {
		"lines": [
			["Rudra", "Leave this place. Now."],
			["Amrutha", "He told me a lamp does not fight the dark."],
			["", "Your flashlight dims. Something cold passes through you — and the room comes back."],
			["Amrutha", "Try again. Kindly, this time."],
		],
	},
	"finale_beat3": {
		"lines": [
			["Amrutha", "You knew what I wanted to be. Do you know what I wanted to hear?"],
		],
	},
	"finale_b3_letter": {
		"lines": [
			["", "You read Nandu's unsent letter aloud."],
			["Rudra", "'I chose you. I was going to tell you the day after the fest.'"],
			["Amrutha", "He chose me."],
			["", "The red marks around Kiran's throat fade like breath on glass. Kiran slides to the floor, sobbing."],
		],
	},
	"finale_b3_father": {
		"lines": [
			["Rudra", "He left the light on for you. In his last letter. He never stopped leaving it on."],
			["Amrutha", "Appa..."],
			["", "The air in the dining room warms by one degree, then another."],
		],
	},
	"finale_b3_plain": {
		"lines": [
			["Rudra", "Amrutha Parandhamaiah. You were here. You were loved. You can rest now."],
			["Amrutha", "That's my name. Nobody has said it kindly in a long time."],
		],
	},
	"finale_b3_take_her": {
		"lines": [
			["Rudra", "She's yours. Take her."],
			["Amrutha", "You sound like them."],
		],
	},
	"finale_b3_surrender": {
		"lines": [
			["", "You lower the flashlight. Perhaps understanding is the same as surrender."],
			["Amrutha", "Then stay."],
		],
	},
	"finale_retry": {
		"lines": [
			["", "The dining room settles around you again, as if the last minute has not happened yet."],
			["Amrutha", "You came to see what happened to me. Then say it. What happened?"],
		],
	},
}
