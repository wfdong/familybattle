extends MenuPage

# Keep these disclosures in sync with docs/PRIVACY_POLICY.md and the published policy.
const SECTIONS := [
	["Playing and saving", "You can play offline without a Family Battle account. Your device saves sound, vibration, Reduced Motion, Computer difficulty and tournament progress. BITCRAFT LABS does not receive these records. Your device's backup settings may include app data."],
	["Device input", "Touch and device-motion readings are processed on the device. The game engine reads available motion sensors. Family Battle does not save or send those readings."],
	["Purchases", "Apple handles prices, payments and restores through the App Store. Family Battle checks verified purchase information on your device to unlock Full Game. BITCRAFT LABS does not receive your Apple Account credentials or payment details."],
	["Ads and children's privacy", "Family Battle has no advertising, tracking, in-app analytics, chat or player profiles. The grown-up check for purchases uses a short maths question on your device. It does not ask for a name, age or contact details."],
	["Deleting local data", "End a tournament to discard its saved progress. Delete App in iOS or iPadOS to remove the local app copy and its data. Offload App can keep that data. Deleting the app does not delete Apple's purchase history. Use Restore Purchases with the Apple Account that bought Full Game."],
	["Contact and updates", "Adults can contact BITCRAFT LABS through App Support on the Family Battle App Store page. Check the App Store privacy policy for the latest published policy."],
]


func _ready() -> void:
	super._ready()
	add_heading("Privacy Policy", "Family Battle · BITCRAFT LABS")
	_add_back_button(&"PrivacyBackTop")
	for section: Array in SECTIONS:
		var heading := BattleUI.display(section[0], 30)
		heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(heading)
		var paragraph := BattleUI.label(section[1], BattleUI.BODY_SIZE, BattleUI.NAVY)
		paragraph.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(paragraph)
	var notices := AcceptDialog.new()
	notices.name = &"SourceNotices"
	notices.title = "Open Source Notices"
	var notices_text := RichTextLabel.new()
	notices_text.name = &"NoticeText"
	notices_text.accessibility_name = "Open source license notices"
	notices_text.add_theme_font_size_override("normal_font_size", 24)
	notices.add_child(notices_text)
	add_child(notices)
	var open_notices := BattleUI.button("Open Source Notices", func() -> void:
		if notices_text.text.is_empty():
			notices_text.text = _license_notices()
		notices.popup_centered_ratio(0.85)
	, &"QuietButton")
	open_notices.name = &"OpenSourceNotices"
	body.add_child(open_notices)
	_add_back_button(&"PrivacyBack")


func _add_back_button(node_name: StringName) -> void:
	var button := BattleUI.button("Back to Settings", SceneRouter.show_settings, &"QuietButton")
	button.name = node_name
	body.add_child(button)


func _license_notices() -> String:
	var notices := PackedStringArray(["Godot Engine", Engine.get_license_text(), "Third-party components"])
	for component: Dictionary in Engine.get_copyright_info():
		notices.append(component["name"])
		for part: Dictionary in component["parts"]:
			for holder: String in part["copyright"]:
				notices.append(holder)
			notices.append("License: " + String(part["license"]))
		notices.append("")
	var licenses := Engine.get_license_info()
	for license_name: String in licenses:
		notices.append(license_name)
		notices.append(licenses[license_name])
	return "\n".join(notices)
