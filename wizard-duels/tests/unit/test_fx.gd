extends GdUnitTestSuite
## The light effects: every spell has them and there are never too many sparks for a phone.


func test_every_spell_has_effects_and_sparks_are_limited() -> void:
	var fx: SpellFx = auto_free(SpellFx.new())
	for id: StringName in SpellBook.CHOICE + [SpellBook.BASIC, SpellBook.STUN]:
		var s := SpellBook.get_spell(id)
		fx.cast(Vector2.ZERO, s, 1.0)
		var before := fx.count()
		fx.impact(s, Vector2.ZERO, Vector2.ZERO, 1.0, true)
		assert_int(fx.count()).is_greater_equal(mini(before + 10, SpellFx.MAX_PARTICLES))
		assert_int(fx.count()).is_less_equal(SpellFx.MAX_PARTICLES)
	for i in 180:
		fx._process(1.0 / 60.0)
	assert_int(fx.count()).is_equal(0)


func test_slow_phones_get_fewer_sparks() -> void:
	var fx: SpellFx = auto_free(SpellFx.new())
	for i in 120:
		fx._process(1.0 / 25.0)
	assert_float(fx.detail).is_equal(SpellFx.LEAST_DETAIL)
	for i in 900:
		fx._process(1.0 / 60.0)
	assert_float(fx.detail).is_equal(1.0)
