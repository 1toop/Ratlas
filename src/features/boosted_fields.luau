return function(context)
	local function getBoostedFields()
		local boostedList = {}

		for k, field in pairs(context.buffs().Fields) do
			if
				(not context.cfg().boosters.fieldsblacklist or not context.cfg().boosters.fieldsblacklist[k])
				and (k ~= "Coconut Field" or context.mobCooldown(context.monsterSpawners().CoconutCrab))
			then
				local insert = table.insert
				local v120 = boostedList
				local fieldEntry = { field = k, percent = field.Percent.Size.Y.Scale }
				local tonumber_ = tonumber
				local amountText = string.gsub(field.Text.Text, "x", "")
				fieldEntry.amount = tonumber_(amountText) or 1
				insert(v120, fieldEntry)
			end
		end

		table.sort(boostedList, function(entryA, entryB)
			local amount = entryA.amount
			local amount2 = entryB.amount

			if not entryA.wind then
				amount += 10
			end

			if not entryB.wind then
				amount2 += 10
			end

			if amount == amount2 then
				if
					entryA.field == "Strawberry Field"
					or entryA.field == "Coconut Field"
					or entryA.field == "Pine Tree Forest"
				then
					amount += 3
				elseif entryA.field ~= "Pepper Patch" then
					if entryA.field == "Rose Field" then
						amount += 1
					end
				else
					amount += 2
				end

				if
					entryB.field == "Strawberry Field"
					or entryB.field == "Coconut Field"
					or entryB.field == "Pine Tree Forest"
				then
					amount2 += 3
				elseif entryB.field ~= "Pepper Patch" then
					if entryB.field == "Rose Field" then
						amount2 += 1
					end
				else
					amount2 += 2
				end
			end

			return amount > amount2
		end)

		local topField = boostedList[1]
		local wanted = context.cfg().boosters.wanted

		if topField then
			wanted -= topField.amount
		end

		return topField, wanted
	end
	local pickBoostedField
	pickBoostedField = function(v119, v120)
		if not v119 then
			if not v120 then
				local candidates = {}

				if context.cfg().toys.farmwinds then
					for k, wind in pairs(context.buffs().Winds) do
						if not context.cfg().toys.windsblacklist or not context.cfg().toys.windsblacklist[k] then
							table.insert(candidates, { field = k, amount = wind, wind = true })
						end
					end
				end

				if context.cfg().boosters.enabled2 then
					for k, field in pairs(context.buffs().Fields) do
						local tonumber_ = tonumber
						local amountText = string.gsub(field.Text.Text, "x", "")
						local boostAmount = tonumber_(amountText) or 1

						if
							context.cfg().boosters.min <= boostAmount
							and (not context.cfg().boosters.fieldsblacklist or not context.cfg().boosters.fieldsblacklist[k])
							and (k ~= "Coconut Field" or context.mobCooldown(context.monsterSpawners().CoconutCrab))
						then
							table.insert(candidates, { field = k, amount = boostAmount })
						end
					end
				end

				table.sort(candidates, function(entryA, entryB)
					local amount = entryA.amount
					local amount2 = entryB.amount

					if not entryA.wind then
						amount += 10
					end

					if not entryB.wind then
						amount2 += 10
					end

					if amount == amount2 then
						if
							entryA.field == "Pepper Patch"
							or entryA.field == "Coconut Field"
							or entryA.field == "Pine Tree Forest"
						then
							amount += 3
						elseif entryA.field ~= "Rose Field" then
							if entryA.field == "Strawberry Field" then
								amount += 1
							end
						else
							amount += 2
						end

						if
							entryB.field == "Pepper Patch"
							or entryB.field == "Coconut Field"
							or entryB.field == "Pine Tree Forest"
						then
							amount2 += 3
						elseif entryB.field ~= "Rose Field" then
							if entryB.field == "Strawberry Field" then
								amount2 += 1
							end
						else
							amount2 += 2
						end
					end

					return amount > amount2
				end)

				local bestCandidate = candidates[1]

				if bestCandidate then
					context.setField(bestCandidate.field)
				end
			else
				local loadedDice = context.cfg().boosters.allowed["Loaded Dice"]
				local fieldDice = context.cfg().boosters.allowed["Field Dice"]
				local glitter = context.cfg().boosters.allowed.Glitter
				local topBoostField, remainingBoost = getBoostedFields()

				if
					remainingBoost > 0
					and not (
						not context.cfg().boosters.allowed["Blue Field Booster"]
						or not context.state().bluehq
						or pickBoostedField(true)
					)
				then
					context.toyUse():Do("Blue Field Booster")
					topBoostField, remainingBoost = getBoostedFields()
				end

				if
					remainingBoost > 0
					and not (
						not context.cfg().boosters.allowed["Field Booster"]
						or not (not not (context.state().bees >= 25) and not pickBoostedField(true))
					)
				then
					context.toyUse():Do("Field Booster")
					topBoostField, remainingBoost = getBoostedFields()
				end

				if
					remainingBoost > 0
					and not (
						not context.cfg().boosters.allowed["Red Field Booster"]
						or not (
							not not (context.state().bees >= 15)
							and not (not context.state().redhq or pickBoostedField(true))
						)
					)
				then
					context.toyUse():Do("Red Field Booster")
					topBoostField, remainingBoost = getBoostedFields()
				end

				if not (not loadedDice and not fieldDice and not glitter) then
					local glitter2 = context.cache().Materials.glitter
					local usedice = context.cache().Materials.usedice
					local loaded = context.cache().Materials.loaded
					local chosenBooster = nil
					local dice1field = context.cache().Materials.dice1field
					local dice2field = context.cache().Materials.dice2field
					local field = topBoostField and topBoostField.field or context.cfg().autofarm.field1

					if
						context.cfg().boosters.wanted > 2
						and not (not topBoostField or topBoostField.amount ~= 1 or not glitter2)
					then
						local time = glitter2.time

						if os.time() - time < 900 then
							field = glitter2.field
						end
					end

					if not (remainingBoost ~= 0 or not topBoostField) then
						local ok7, time

						if
							not fieldDice
							or not (
								not loadedDice
									and not (not (topBoostField.percent < 0.3) or not (topBoostField.percent > 0.1))
								or not (
									not loadedDice
									or not (topBoostField.percent * 15 < 2)
									or not (topBoostField.percent * 15 > 0.5)
								)
							)
						then
							if
								not (
									not glitter
									or not (
										not loadedDice and topBoostField.percent < 0.1
										or not (not loadedDice or not (topBoostField.percent * 15 < 0.5))
									)
								)
							then
								ok7 = not glitter2 or glitter2.field ~= field

								if ok7 then
									if not usedice or os.time() - usedice > 2 then
										chosenBooster = "Glitter"
									end
								else
									time = glitter2.time
									ok7 = not not (os.time() - time > 905)

									if ok7 then
										if not usedice or os.time() - usedice > 2 then
											chosenBooster = "Glitter"
										end
									end
								end
							end
						else
							local ok8 = not dice1field

							if not ok8 then
								local time2 = dice1field.time
								ok8 = os.time() - time2 > 720
							end

							if ok8 then
								if not usedice or os.time() - usedice > 2 then
									chosenBooster = "Field Dice"
								elseif
									not (
										not glitter
										or not (
											not loadedDice and topBoostField.percent < 0.1
											or not (not loadedDice or not (topBoostField.percent * 15 < 0.5))
										)
									)
								then
									ok7 = not glitter2 or glitter2.field ~= field

									if ok7 then
										if not usedice or os.time() - usedice > 2 then
											chosenBooster = "Glitter"
										end
									else
										time = glitter2.time
										ok7 = not not (os.time() - time > 905)

										if ok7 then
											if not usedice or os.time() - usedice > 2 then
												chosenBooster = "Glitter"
											end
										end
									end
								end
							elseif dice1field.field ~= field then
								local ok9 = not dice2field

								if not ok9 then
									local time2 = dice2field.time
									ok9 = os.time() - time2 > 720
										or dice2field.field1 ~= field and dice2field.field2 ~= field
								end

								if ok9 then
									if not usedice or os.time() - usedice > 2 then
										chosenBooster = "Field Dice"
									elseif
										not (
											not glitter
											or not (
												not loadedDice and topBoostField.percent < 0.1
												or not (not loadedDice or not (topBoostField.percent * 15 < 0.5))
											)
										)
									then
										ok7 = not glitter2 or glitter2.field ~= field

										if ok7 then
											if not usedice or os.time() - usedice > 2 then
												chosenBooster = "Glitter"
											end
										else
											time = glitter2.time
											ok7 = not not (os.time() - time > 905)

											if ok7 then
												if not usedice or os.time() - usedice > 2 then
													chosenBooster = "Glitter"
												end
											end
										end
									end
								elseif
									not (
										not glitter
										or not (
											not loadedDice and topBoostField.percent < 0.1
											or not (not loadedDice or not (topBoostField.percent * 15 < 0.5))
										)
									)
								then
									ok7 = not glitter2 or glitter2.field ~= field

									if ok7 then
										if not usedice or os.time() - usedice > 2 then
											chosenBooster = "Glitter"
										end
									else
										time = glitter2.time
										ok7 = not not (os.time() - time > 905)

										if ok7 then
											if not usedice or os.time() - usedice > 2 then
												chosenBooster = "Glitter"
											end
										end
									end
								end
							elseif
								not (
									not glitter
									or not (
										not loadedDice and topBoostField.percent < 0.1
										or not (not loadedDice or not (topBoostField.percent * 15 < 0.5))
									)
								)
							then
								if not glitter2 or glitter2.field ~= field then
									if not usedice or os.time() - usedice > 2 then
										chosenBooster = "Glitter"
									end
								else
									time = glitter2.time

									if os.time() - time > 905 then
										if not usedice or os.time() - usedice > 2 then
											chosenBooster = "Glitter"
										end
									end
								end
							end
						end
					elseif
						remainingBoost > 0
						and (not context.cfg().boosters.required or remainingBoost < context.cfg().boosters.wanted)
					then
						if
							not loadedDice
							or not (
								not fieldDice
								and not glitter
								and (not usedice or not not (os.time() - usedice > 2))
								and not (
									not (context.cfg().boosters.wanted < 4)
									or not context.inventory():Has({ ["Loaded Dice"] = 1 }, true, true)
								)
							)
						then
							if
								not loadedDice
								and not (
									not fieldDice
									or not (
										not glitter
										and (not usedice or not not (os.time() - usedice > 2))
										and (
											context.cfg().boosters.wanted == 1
											or not (not topBoostField or not (topBoostField.percent < 0.3))
										)
									)
								)
							then
								chosenBooster = "Field Dice"
							else
								local ok2, time, ok3, time2, ok4, time3, time4, ok6, time5

								if not loadedDice and not fieldDice and glitter then
									local ok = not glitter2

									if not ok then
										local time6 = glitter2.time
										ok = not not (os.time() - time6 > 905)
									end

									if ok then
										chosenBooster = "Glitter"
									elseif
										not (
											not loadedDice
											or not (
												not not (remainingBoost > 2)
												and (not usedice or not not (os.time() - usedice > 2))
											)
										)
									then
										local ok5 = not dice1field

										if not ok5 then
											time4 = dice1field.time
											ok5 = os.time() - time4 > 780

											if ok5 then
												if context.inventory():Has({ ["Loaded Dice"] = 1 }, true) then
													chosenBooster = "Loaded Dice"
												elseif
													not glitter
													or not (
														(not usedice or not not (os.time() - usedice > 2))
														and (not loaded or not not (os.time() - loaded > 120))
														and not (not fieldDice and not loadedDice)
													)
												then
													if
														not (
															not fieldDice
															or not (not usedice or not not (os.time() - usedice > 2))
														)
													then
														ok2 = not dice1field

														if ok2 then
															chosenBooster = "Field Dice"
														else
															time = dice1field.time
															ok2 = os.time() - time > 720

															if ok2 then
																chosenBooster = "Field Dice"
															elseif dice1field.field ~= field then
																ok3 = not dice2field

																if not ok3 then
																	time2 = dice2field.time
																	ok3 = os.time() - time2 > 720
																		or dice2field.field1 ~= field
																			and dice2field.field2 ~= field
																end

																if ok3 then
																	chosenBooster = "Field Dice"
																end
															end
														end
													end
												else
													ok4 = not glitter2 or glitter2.field ~= field

													if ok4 then
														chosenBooster = "Glitter"
													else
														time3 = glitter2.time
														ok4 = not not (os.time() - time3 > 905)

														if ok4 then
															chosenBooster = "Glitter"
														elseif
															not (
																not fieldDice
																or not (
																	not usedice or not not (os.time() - usedice > 2)
																)
															)
														then
															ok2 = not dice1field

															if ok2 then
																chosenBooster = "Field Dice"
															else
																time = dice1field.time
																ok2 = os.time() - time > 720

																if ok2 then
																	chosenBooster = "Field Dice"
																elseif dice1field.field ~= field then
																	ok3 = not dice2field

																	if not ok3 then
																		time2 = dice2field.time
																		ok3 = os.time() - time2 > 720
																			or dice2field.field1 ~= field
																				and dice2field.field2 ~= field
																	end

																	if ok3 then
																		chosenBooster = "Field Dice"
																	end
																end
															end
														end
													end
												end
											elseif dice1field.field ~= field then
												ok6 = not dice2field

												if not ok6 then
													time5 = dice2field.time
													ok6 = os.time() - time5 > 720
														or dice2field.field1 ~= field and dice2field.field2 ~= field
												end

												if ok6 then
													if context.inventory():Has({ ["Loaded Dice"] = 1 }, true) then
														chosenBooster = "Loaded Dice"
													elseif
														not glitter
														or not (
															(not usedice or not not (os.time() - usedice > 2))
															and (not loaded or not not (os.time() - loaded > 120))
															and not (not fieldDice and not loadedDice)
														)
													then
														if
															not (
																not fieldDice
																or not (
																	not usedice or not not (os.time() - usedice > 2)
																)
															)
														then
															ok2 = not dice1field

															if ok2 then
																chosenBooster = "Field Dice"
															else
																time = dice1field.time
																ok2 = os.time() - time > 720

																if ok2 then
																	chosenBooster = "Field Dice"
																elseif dice1field.field ~= field then
																	ok3 = not dice2field

																	if not ok3 then
																		time2 = dice2field.time
																		ok3 = os.time() - time2 > 720
																			or dice2field.field1 ~= field
																				and dice2field.field2 ~= field
																	end

																	if ok3 then
																		chosenBooster = "Field Dice"
																	end
																end
															end
														end
													else
														ok4 = not glitter2 or glitter2.field ~= field

														if ok4 then
															chosenBooster = "Glitter"
														else
															time3 = glitter2.time
															ok4 = not not (os.time() - time3 > 905)

															if ok4 then
																chosenBooster = "Glitter"
															elseif
																not (
																	not fieldDice
																	or not (
																		not usedice or not not (os.time() - usedice > 2)
																	)
																)
															then
																ok2 = not dice1field

																if ok2 then
																	chosenBooster = "Field Dice"
																else
																	time = dice1field.time
																	ok2 = os.time() - time > 720

																	if ok2 then
																		chosenBooster = "Field Dice"
																	elseif dice1field.field ~= field then
																		ok3 = not dice2field

																		if not ok3 then
																			time2 = dice2field.time
																			ok3 = os.time() - time2 > 720
																				or dice2field.field1 ~= field
																					and dice2field.field2 ~= field
																		end

																		if ok3 then
																			chosenBooster = "Field Dice"
																		end
																	end
																end
															end
														end
													end
												elseif
													not glitter
													or not (
														(not usedice or not not (os.time() - usedice > 2))
														and (not loaded or not not (os.time() - loaded > 120))
														and not (not fieldDice and not loadedDice)
													)
												then
													if
														not (
															not fieldDice
															or not (not usedice or not not (os.time() - usedice > 2))
														)
													then
														ok2 = not dice1field

														if ok2 then
															chosenBooster = "Field Dice"
														else
															time = dice1field.time
															ok2 = os.time() - time > 720

															if ok2 then
																chosenBooster = "Field Dice"
															elseif dice1field.field ~= field then
																ok3 = not dice2field

																if not ok3 then
																	time2 = dice2field.time
																	ok3 = os.time() - time2 > 720
																		or dice2field.field1 ~= field
																			and dice2field.field2 ~= field
																end

																if ok3 then
																	chosenBooster = "Field Dice"
																end
															end
														end
													end
												else
													ok4 = not glitter2 or glitter2.field ~= field

													if ok4 then
														chosenBooster = "Glitter"
													else
														time3 = glitter2.time
														ok4 = not not (os.time() - time3 > 905)

														if ok4 then
															chosenBooster = "Glitter"
														elseif
															not (
																not fieldDice
																or not (
																	not usedice or not not (os.time() - usedice > 2)
																)
															)
														then
															ok2 = not dice1field

															if ok2 then
																chosenBooster = "Field Dice"
															else
																time = dice1field.time
																ok2 = os.time() - time > 720

																if ok2 then
																	chosenBooster = "Field Dice"
																elseif dice1field.field ~= field then
																	ok3 = not dice2field

																	if not ok3 then
																		time2 = dice2field.time
																		ok3 = os.time() - time2 > 720
																			or dice2field.field1 ~= field
																				and dice2field.field2 ~= field
																	end

																	if ok3 then
																		chosenBooster = "Field Dice"
																	end
																end
															end
														end
													end
												end
											elseif
												not glitter
												or not (
													(not usedice or not not (os.time() - usedice > 2))
													and (not loaded or not not (os.time() - loaded > 120))
													and not (not fieldDice and not loadedDice)
												)
											then
												if
													not (
														not fieldDice
														or not (not usedice or not not (os.time() - usedice > 2))
													)
												then
													ok2 = not dice1field

													if ok2 then
														chosenBooster = "Field Dice"
													else
														time = dice1field.time
														ok2 = os.time() - time > 720

														if ok2 then
															chosenBooster = "Field Dice"
														elseif dice1field.field ~= field then
															ok3 = not dice2field

															if not ok3 then
																time2 = dice2field.time
																ok3 = os.time() - time2 > 720
																	or dice2field.field1 ~= field
																		and dice2field.field2 ~= field
															end

															if ok3 then
																chosenBooster = "Field Dice"
															end
														end
													end
												end
											else
												ok4 = not glitter2 or glitter2.field ~= field

												if ok4 then
													chosenBooster = "Glitter"
												else
													time3 = glitter2.time
													ok4 = not not (os.time() - time3 > 905)

													if ok4 then
														chosenBooster = "Glitter"
													elseif
														not (
															not fieldDice
															or not (not usedice or not not (os.time() - usedice > 2))
														)
													then
														ok2 = not dice1field

														if ok2 then
															chosenBooster = "Field Dice"
														else
															time = dice1field.time
															ok2 = os.time() - time > 720

															if ok2 then
																chosenBooster = "Field Dice"
															elseif dice1field.field ~= field then
																ok3 = not dice2field

																if not ok3 then
																	time2 = dice2field.time
																	ok3 = os.time() - time2 > 720
																		or dice2field.field1 ~= field
																			and dice2field.field2 ~= field
																end

																if ok3 then
																	chosenBooster = "Field Dice"
																end
															end
														end
													end
												end
											end
										elseif context.inventory():Has({ ["Loaded Dice"] = 1 }, true) then
											chosenBooster = "Loaded Dice"
										elseif
											not glitter
											or not (
												(not usedice or not not (os.time() - usedice > 2))
												and (not loaded or not not (os.time() - loaded > 120))
												and not (not fieldDice and not loadedDice)
											)
										then
											if
												not (
													not fieldDice
													or not (not usedice or not not (os.time() - usedice > 2))
												)
											then
												ok2 = not dice1field

												if ok2 then
													chosenBooster = "Field Dice"
												else
													time = dice1field.time
													ok2 = os.time() - time > 720

													if ok2 then
														chosenBooster = "Field Dice"
													elseif dice1field.field ~= field then
														ok3 = not dice2field

														if not ok3 then
															time2 = dice2field.time
															ok3 = os.time() - time2 > 720
																or dice2field.field1 ~= field
																	and dice2field.field2 ~= field
														end

														if ok3 then
															chosenBooster = "Field Dice"
														end
													end
												end
											end
										else
											ok4 = not glitter2 or glitter2.field ~= field

											if ok4 then
												chosenBooster = "Glitter"
											else
												time3 = glitter2.time
												ok4 = not not (os.time() - time3 > 905)

												if ok4 then
													chosenBooster = "Glitter"
												elseif
													not (
														not fieldDice
														or not (not usedice or not not (os.time() - usedice > 2))
													)
												then
													ok2 = not dice1field

													if ok2 then
														chosenBooster = "Field Dice"
													else
														time = dice1field.time
														ok2 = os.time() - time > 720

														if ok2 then
															chosenBooster = "Field Dice"
														elseif dice1field.field ~= field then
															ok3 = not dice2field

															if not ok3 then
																time2 = dice2field.time
																ok3 = os.time() - time2 > 720
																	or dice2field.field1 ~= field
																		and dice2field.field2 ~= field
															end

															if ok3 then
																chosenBooster = "Field Dice"
															end
														end
													end
												end
											end
										end
									elseif
										not glitter
										or not (
											(not usedice or not not (os.time() - usedice > 2))
											and (not loaded or not not (os.time() - loaded > 120))
											and not (not fieldDice and not loadedDice)
										)
									then
										if
											not (
												not fieldDice or not (not usedice or not not (os.time() - usedice > 2))
											)
										then
											ok2 = not dice1field

											if ok2 then
												chosenBooster = "Field Dice"
											else
												time = dice1field.time
												ok2 = os.time() - time > 720

												if ok2 then
													chosenBooster = "Field Dice"
												elseif dice1field.field ~= field then
													ok3 = not dice2field

													if not ok3 then
														time2 = dice2field.time
														ok3 = os.time() - time2 > 720
															or dice2field.field1 ~= field
																and dice2field.field2 ~= field
													end

													if ok3 then
														chosenBooster = "Field Dice"
													end
												end
											end
										end
									else
										ok4 = not glitter2 or glitter2.field ~= field

										if ok4 then
											chosenBooster = "Glitter"
										else
											time3 = glitter2.time
											ok4 = not not (os.time() - time3 > 905)

											if ok4 then
												chosenBooster = "Glitter"
											elseif
												not (
													not fieldDice
													or not (not usedice or not not (os.time() - usedice > 2))
												)
											then
												ok2 = not dice1field

												if ok2 then
													chosenBooster = "Field Dice"
												else
													time = dice1field.time
													ok2 = os.time() - time > 720

													if ok2 then
														chosenBooster = "Field Dice"
													elseif dice1field.field ~= field then
														ok3 = not dice2field

														if not ok3 then
															time2 = dice2field.time
															ok3 = os.time() - time2 > 720
																or dice2field.field1 ~= field
																	and dice2field.field2 ~= field
														end

														if ok3 then
															chosenBooster = "Field Dice"
														end
													end
												end
											end
										end
									end
								elseif
									not loadedDice
									or not (
										not not (remainingBoost > 2)
										and (not usedice or not not (os.time() - usedice > 2))
									)
								then
									if
										not glitter
										or not (
											(not usedice or not not (os.time() - usedice > 2))
											and (not loaded or not not (os.time() - loaded > 120))
											and not (not fieldDice and not loadedDice)
										)
									then
										if
											not (
												not fieldDice or not (not usedice or not not (os.time() - usedice > 2))
											)
										then
											ok2 = not dice1field

											if ok2 then
												chosenBooster = "Field Dice"
											else
												time = dice1field.time
												ok2 = os.time() - time > 720

												if ok2 then
													chosenBooster = "Field Dice"
												elseif dice1field.field ~= field then
													ok3 = not dice2field

													if not ok3 then
														time2 = dice2field.time
														ok3 = os.time() - time2 > 720
															or dice2field.field1 ~= field
																and dice2field.field2 ~= field
													end

													if ok3 then
														chosenBooster = "Field Dice"
													end
												end
											end
										end
									else
										ok4 = not glitter2 or glitter2.field ~= field

										if ok4 then
											chosenBooster = "Glitter"
										else
											time3 = glitter2.time
											ok4 = not not (os.time() - time3 > 905)

											if ok4 then
												chosenBooster = "Glitter"
											elseif
												not (
													not fieldDice
													or not (not usedice or not not (os.time() - usedice > 2))
												)
											then
												ok2 = not dice1field

												if ok2 then
													chosenBooster = "Field Dice"
												else
													time = dice1field.time
													ok2 = os.time() - time > 720

													if ok2 then
														chosenBooster = "Field Dice"
													elseif dice1field.field ~= field then
														ok3 = not dice2field

														if not ok3 then
															time2 = dice2field.time
															ok3 = os.time() - time2 > 720
																or dice2field.field1 ~= field
																	and dice2field.field2 ~= field
														end

														if ok3 then
															chosenBooster = "Field Dice"
														end
													end
												end
											end
										end
									end
								elseif dice1field then
									time4 = dice1field.time

									if os.time() - time4 > 780 then
										if context.inventory():Has({ ["Loaded Dice"] = 1 }, true) then
											chosenBooster = "Loaded Dice"
										elseif
											not glitter
											or not (
												(not usedice or not not (os.time() - usedice > 2))
												and (not loaded or not not (os.time() - loaded > 120))
												and not (not fieldDice and not loadedDice)
											)
										then
											if
												not (
													not fieldDice
													or not (not usedice or not not (os.time() - usedice > 2))
												)
											then
												ok2 = not dice1field

												if ok2 then
													chosenBooster = "Field Dice"
												else
													time = dice1field.time
													ok2 = os.time() - time > 720

													if ok2 then
														chosenBooster = "Field Dice"
													elseif dice1field.field ~= field then
														ok3 = not dice2field

														if not ok3 then
															time2 = dice2field.time
															ok3 = os.time() - time2 > 720
																or dice2field.field1 ~= field
																	and dice2field.field2 ~= field
														end

														if ok3 then
															chosenBooster = "Field Dice"
														end
													end
												end
											end
										else
											ok4 = not glitter2 or glitter2.field ~= field

											if ok4 then
												chosenBooster = "Glitter"
											else
												time3 = glitter2.time
												ok4 = not not (os.time() - time3 > 905)

												if ok4 then
													chosenBooster = "Glitter"
												elseif
													not (
														not fieldDice
														or not (not usedice or not not (os.time() - usedice > 2))
													)
												then
													ok2 = not dice1field

													if ok2 then
														chosenBooster = "Field Dice"
													else
														time = dice1field.time
														ok2 = os.time() - time > 720

														if ok2 then
															chosenBooster = "Field Dice"
														elseif dice1field.field ~= field then
															ok3 = not dice2field

															if not ok3 then
																time2 = dice2field.time
																ok3 = os.time() - time2 > 720
																	or dice2field.field1 ~= field
																		and dice2field.field2 ~= field
															end

															if ok3 then
																chosenBooster = "Field Dice"
															end
														end
													end
												end
											end
										end
									elseif dice1field.field ~= field then
										ok6 = not dice2field

										if not ok6 then
											time5 = dice2field.time
											ok6 = os.time() - time5 > 720
												or dice2field.field1 ~= field and dice2field.field2 ~= field
										end

										if ok6 then
											if context.inventory():Has({ ["Loaded Dice"] = 1 }, true) then
												chosenBooster = "Loaded Dice"
											elseif
												not glitter
												or not (
													(not usedice or not not (os.time() - usedice > 2))
													and (not loaded or not not (os.time() - loaded > 120))
													and not (not fieldDice and not loadedDice)
												)
											then
												if
													not (
														not fieldDice
														or not (not usedice or not not (os.time() - usedice > 2))
													)
												then
													ok2 = not dice1field

													if ok2 then
														chosenBooster = "Field Dice"
													else
														time = dice1field.time
														ok2 = os.time() - time > 720

														if ok2 then
															chosenBooster = "Field Dice"
														elseif dice1field.field ~= field then
															ok3 = not dice2field

															if not ok3 then
																time2 = dice2field.time
																ok3 = os.time() - time2 > 720
																	or dice2field.field1 ~= field
																		and dice2field.field2 ~= field
															end

															if ok3 then
																chosenBooster = "Field Dice"
															end
														end
													end
												end
											else
												ok4 = not glitter2 or glitter2.field ~= field

												if ok4 then
													chosenBooster = "Glitter"
												else
													time3 = glitter2.time
													ok4 = not not (os.time() - time3 > 905)

													if ok4 then
														chosenBooster = "Glitter"
													elseif
														not (
															not fieldDice
															or not (not usedice or not not (os.time() - usedice > 2))
														)
													then
														ok2 = not dice1field

														if ok2 then
															chosenBooster = "Field Dice"
														else
															time = dice1field.time
															ok2 = os.time() - time > 720

															if ok2 then
																chosenBooster = "Field Dice"
															elseif dice1field.field ~= field then
																ok3 = not dice2field

																if not ok3 then
																	time2 = dice2field.time
																	ok3 = os.time() - time2 > 720
																		or dice2field.field1 ~= field
																			and dice2field.field2 ~= field
																end

																if ok3 then
																	chosenBooster = "Field Dice"
																end
															end
														end
													end
												end
											end
										elseif
											not glitter
											or not (
												(not usedice or not not (os.time() - usedice > 2))
												and (not loaded or not not (os.time() - loaded > 120))
												and not (not fieldDice and not loadedDice)
											)
										then
											if
												not (
													not fieldDice
													or not (not usedice or not not (os.time() - usedice > 2))
												)
											then
												ok2 = not dice1field

												if ok2 then
													chosenBooster = "Field Dice"
												else
													time = dice1field.time
													ok2 = os.time() - time > 720

													if ok2 then
														chosenBooster = "Field Dice"
													elseif dice1field.field ~= field then
														ok3 = not dice2field

														if not ok3 then
															time2 = dice2field.time
															ok3 = os.time() - time2 > 720
																or dice2field.field1 ~= field
																	and dice2field.field2 ~= field
														end

														if ok3 then
															chosenBooster = "Field Dice"
														end
													end
												end
											end
										else
											ok4 = not glitter2 or glitter2.field ~= field

											if ok4 then
												chosenBooster = "Glitter"
											else
												time3 = glitter2.time
												ok4 = not not (os.time() - time3 > 905)

												if ok4 then
													chosenBooster = "Glitter"
												elseif
													not (
														not fieldDice
														or not (not usedice or not not (os.time() - usedice > 2))
													)
												then
													ok2 = not dice1field

													if ok2 then
														chosenBooster = "Field Dice"
													else
														time = dice1field.time
														ok2 = os.time() - time > 720

														if ok2 then
															chosenBooster = "Field Dice"
														elseif dice1field.field ~= field then
															ok3 = not dice2field

															if not ok3 then
																time2 = dice2field.time
																ok3 = os.time() - time2 > 720
																	or dice2field.field1 ~= field
																		and dice2field.field2 ~= field
															end

															if ok3 then
																chosenBooster = "Field Dice"
															end
														end
													end
												end
											end
										end
									elseif
										not glitter
										or not (
											(not usedice or not not (os.time() - usedice > 2))
											and (not loaded or not not (os.time() - loaded > 120))
											and not (not fieldDice and not loadedDice)
										)
									then
										if
											not (
												not fieldDice or not (not usedice or not not (os.time() - usedice > 2))
											)
										then
											ok2 = not dice1field

											if ok2 then
												chosenBooster = "Field Dice"
											else
												time = dice1field.time
												ok2 = os.time() - time > 720

												if ok2 then
													chosenBooster = "Field Dice"
												elseif dice1field.field ~= field then
													ok3 = not dice2field

													if not ok3 then
														time2 = dice2field.time
														ok3 = os.time() - time2 > 720
															or dice2field.field1 ~= field
																and dice2field.field2 ~= field
													end

													if ok3 then
														chosenBooster = "Field Dice"
													end
												end
											end
										end
									elseif not glitter2 or glitter2.field ~= field then
										chosenBooster = "Glitter"
									else
										time3 = glitter2.time

										if os.time() - time3 > 905 then
											chosenBooster = "Glitter"
										elseif
											not (
												not fieldDice or not (not usedice or not not (os.time() - usedice > 2))
											)
										then
											if not dice1field then
												chosenBooster = "Field Dice"
											else
												time = dice1field.time

												if os.time() - time > 720 then
													chosenBooster = "Field Dice"
												elseif dice1field.field ~= field then
													ok3 = not dice2field

													if not ok3 then
														time2 = dice2field.time
														ok3 = os.time() - time2 > 720
															or dice2field.field1 ~= field
																and dice2field.field2 ~= field
													end

													if ok3 then
														chosenBooster = "Field Dice"
													end
												end
											end
										end
									end
								elseif context.inventory():Has({ ["Loaded Dice"] = 1 }, true) then
									chosenBooster = "Loaded Dice"
								elseif
									not glitter
									or not (
										(not usedice or not not (os.time() - usedice > 2))
										and (not loaded or not not (os.time() - loaded > 120))
										and not (not fieldDice and not loadedDice)
									)
								then
									if
										not (not fieldDice or not (not usedice or not not (os.time() - usedice > 2)))
									then
										ok2 = not dice1field

										if ok2 then
											chosenBooster = "Field Dice"
										else
											time = dice1field.time
											ok2 = os.time() - time > 720

											if ok2 then
												chosenBooster = "Field Dice"
											elseif dice1field.field ~= field then
												ok3 = not dice2field

												if not ok3 then
													time2 = dice2field.time
													ok3 = os.time() - time2 > 720
														or dice2field.field1 ~= field and dice2field.field2 ~= field
												end

												if ok3 then
													chosenBooster = "Field Dice"
												end
											end
										end
									end
								else
									ok4 = not glitter2 or glitter2.field ~= field

									if ok4 then
										chosenBooster = "Glitter"
									else
										time3 = glitter2.time
										ok4 = not not (os.time() - time3 > 905)

										if ok4 then
											chosenBooster = "Glitter"
										elseif
											not (
												not fieldDice or not (not usedice or not not (os.time() - usedice > 2))
											)
										then
											ok2 = not dice1field

											if ok2 then
												chosenBooster = "Field Dice"
											else
												time = dice1field.time
												ok2 = os.time() - time > 720

												if ok2 then
													chosenBooster = "Field Dice"
												elseif dice1field.field ~= field then
													ok3 = not dice2field

													if not ok3 then
														time2 = dice2field.time
														ok3 = os.time() - time2 > 720
															or dice2field.field1 ~= field
																and dice2field.field2 ~= field
													end

													if ok3 then
														chosenBooster = "Field Dice"
													end
												end
											end
										end
									end
								end
							end
						else
							chosenBooster = "Loaded Dice"
						end
					end

					if
						chosenBooster == "Loaded Dice"
						or not (
							not chosenBooster
							or not context.inventory():Has({ Glitter = 1, ["Field Dice"] = 1 }, true, true)
						)
					then
						if chosenBooster == "Glitter" or chosenBooster == "Loaded Dice" then
							context.setField(field)
							context.goToField()
						end

						context.logger().log("Using item:", chosenBooster)

						if context.inventory():Use(chosenBooster) then
							if chosenBooster == "Field Dice" then
								context.cache().Materials.usedice = os.time()
								context.saveConfig(true)
							elseif chosenBooster ~= "Loaded Dice" then
								if chosenBooster == "Glitter" or remainingBoost < 1 then
									context.cache().Materials.glitter = { field = field, time = os.time() }
									context.saveConfig(true)
									task.wait(1)
								end
							else
								context.cache().Materials.usedice = os.time()
								context.cache().Materials.loaded = os.time()
								context.saveConfig(true)
								task.wait(1)
							end
						end
					end
				end
			end
		else
			for k, field in pairs(context.buffs().Fields) do
				local tonumber_ = tonumber
				local amountText = string.gsub(field.Text.Text, "x", "")
				if
					context.cfg().boosters.wanted <= (tonumber_(amountText) or 1)
					and (not context.cfg().boosters.fieldsblacklist or not context.cfg().boosters.fieldsblacklist[k])
					and (k ~= "Coconut Field" or context.mobCooldown(context.monsterSpawners().CoconutCrab))
				then
					return true
				end
			end
		end
	end
	return pickBoostedField
end
