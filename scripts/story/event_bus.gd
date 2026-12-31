extends Node
## Global, logic-free signal hub. Systems emit or listen here instead of
## holding references to each other.

signal prompt_changed(text: String)
signal toast(text: String, duration: float)
signal subtitle(speaker: String, text: String, duration: float)
signal clue_added(clue_id: String)
signal objective_changed(text: String)
signal threat_changed(value: int)
signal state_changed
signal chapter_changed(index: int)
signal story_event_requested(event_id: String)
signal death_requested(death_id: String)
signal ending_requested(ending_id: String)
signal world_rebuilt
