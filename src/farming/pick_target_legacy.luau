return function(context)
	local canReachBubble = require("@s/farming/targets/bubbles")(context)
	local pickFlameCluster = require("@s/farming/targets/flame_clusters")(context)
	local pickOrdinary = require("@s/farming/targets/ordinary")(context, pickFlameCluster, canReachBubble)

	local function pickTargetLegacy(opts, view)
		local tracked = view or context.tracked()
		local fallbackToken = nil
		local bestToken = nil
		local bestTarget = nil
		local flameOverride = nil
		local autofarm = context.cfg().autofarm

		if
			not (
				not autofarm.autoxflame
				or not (
					not opts.rbc
					and not opts.nowait
					and not opts.avoid
					and not opts.petals
					and not opts.dupedtokens
					and not opts.ignorefield
					and not opts.range
					and not opts.origin
				)
			)
		then
			for _, child in ipairs(context.state().passivesgrid:GetChildren()) do
				local BG = child:FindFirstChild("BG")
				local Icon = BG and BG:FindFirstChild("Icon")

				if not (not Icon or Icon.Image ~= "rbxassetid://2594637519") then
					if Icon.ImageTransparency == 0 then
						local passiveCount = tonumber(BG.Text.Text)

						if passiveCount >= 18 then
							opts.origin = context.position()
							opts.range = passiveCount >= 22 and 30 or 40
							flameOverride = true
						end
					end

					break
				end
			end
		end

		local linkDistance, tokenIsCached, icon, tokenDistance, buffName, buffTimeLeft, buffTile, timerStart, timerDur, scale, cloudDistance, fuzzDistance, bubbleDistance, flameClusters, bestCluster, flameIsObject, joinedCluster, scorchingStacks, scale2, leafDistance

		if not (not flameOverride and not opts.loot) then
			if not opts.combo then
				return pickOrdinary(opts, tracked, autofarm, bestToken, fallbackToken, bestTarget)
			end

			local comboamount = autofarm.comboamount
			local comboamount2 = tracked.comboamount

			if not (comboamount == 0 or not comboamount2) then
				local time = comboamount2.time

				if not (os.clock() - time > 30 or comboamount2.amount < comboamount) then
					for k in pairs(tracked.tokenlink) do
						if not opts.checkheight or math.abs(k.Position.Y - context.getRootPart().Position.Y) < 6 then
							if not opts.ignorefield or context.getFieldAt(k.Position) then
								if opts.ignorefield then
									continue
								end

								if context.getFieldAt(k.Position) ~= context.currentField() then
									continue
								end
							end

							if not opts.avoid or not context.isPathClear(k.Position, opts.avoid) then
								linkDistance = context.distanceTo(k.Position, true)

								if not bestToken or linkDistance < bestToken.d then
									bestToken = { d = linkDistance, v = k }
								end
							end
						end
					end

					if bestToken then
						return "Token", bestToken.v
					end

					for k in pairs(tracked.tokens) do
						tokenIsCached = k.Name == true
						icon = tokenIsCached and k.Icon or k.FrontDecal.Texture

						if
							not (
								not opts.loot2
									and not (not autofarm.ignorehoneytokens and not opts.loot or not (icon == "rbxassetid://1472135114" or icon == "rbxassetid://2028574353"))
								or not (
									(
										not opts.checkheight
										or math.abs(k.Position.Y - context.getRootPart().Position.Y) < 6
									)
									and not (
										(not opts.ignorefield or context.getFieldAt(k.Position))
											and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
										or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
									)
								)
							)
						then
							tokenDistance = context.distanceTo(k.Position, true)

							if
								not opts.ignoreprio
								and (not bestToken or tokenDistance < bestToken.d)
								and not (
									(not tokenIsCached or not k.Rainbow)
									and not (
										not tokenIsCached and k:FindFirstChild("Spots")
										or not (
											(
												not opts.loot
												or not context.tokenPriority.sprout[string.match(icon, "%d+")]
											)
											and not (
												not opts.loot
												and context.tokenPriority.autofarm[string.match(icon, "%d+")]
											)
										)
									)
								)
							then
								bestToken = { d = tokenDistance, v = k }
							elseif not opts.range or (opts.origin - k.Position).magnitude < opts.range then
								buffName = context.buffNames[icon]
								buffTimeLeft = nil

								if buffName then
									buffTile = context.secureCall()(context.gameApi().BuffTile, buffName)

									if buffTile then
										timerStart = buffTile.TimerStart
										timerDur = buffTile.TimerDur
										buffTimeLeft = (buffTile.TimerDur - (os.time() - timerStart)) / timerDur
									end
								end

								if
									(
										not fallbackToken
										or not (
											(
												not buffTimeLeft
												or not (
													not fallbackToken.timeleft
													or buffTimeLeft < fallbackToken.timeleft
												)
											)
											and not (not fallbackToken.timeleft and tokenDistance < fallbackToken.d)
										)
									)
									and not (
										not opts.loot
										and not opts.skipoverlap
										and not (
											not context.cfg().autofarm.farmballoons2
												and not context.cfg().autofarm.farmmarks
											or context.questTasks:check(k.Position)
										)
									)
								then
									fallbackToken = { d = tokenDistance, v = k, timeleft = buffTimeLeft }
								end
							end
						end
					end

					if bestToken then
						return "Token", bestToken.v
					end

					if not opts.loot then
						if autofarm.farmclouds then
							scale = context.buffs().Cloud and context.buffs().Cloud.Size.Y.Scale or 0

							if scale < 0.25 then
								for k in pairs(tracked.clouds) do
									if
										not (
											(not opts.ignorefield or context.getFieldAt(k.Plane.Position))
												and not (not opts.ignorefield and context.getFieldAt(k.Plane.Position) == context.currentField())
											or not (
												not opts.avoid or not context.isPathClear(k.Plane.Position, opts.avoid)
											)
										)
									then
										cloudDistance = context.distanceTo(k.Plane.Position, true)

										if not bestTarget or cloudDistance < bestTarget.d then
											bestTarget = { d = cloudDistance, v = k.Plane }
										end
									end
								end

								if bestTarget then
									return "Cloud", bestTarget.v
								end
							end
						end

						if autofarm.farmfuzzbombs then
							for k in pairs(tracked.fuzzbombs) do
								if
									not (
										not k:FindFirstChild("Plane")
										or not (
											(not opts.range or (opts.origin - k.Plane.Position).magnitude < opts.range)
											and not (
												(not opts.ignorefield or context.getFieldAt(k.Plane.Position))
													and not (not opts.ignorefield and context.getFieldAt(
														k.Plane.Position
													) == context.currentField())
												or not (
													not opts.avoid
													or not context.isPathClear(k.Plane.Position, opts.avoid)
												)
											)
										)
									)
								then
									fuzzDistance = context.distanceTo(k.Plane.Position, true)

									if not bestTarget or fuzzDistance < bestTarget.d then
										bestTarget = { d = fuzzDistance, v = k.Plane }
									end
								end
							end

							if bestTarget then
								return "Fuzz", bestTarget.v
							end
						end

						if
							not (
								not autofarm.farmbubbles
								and (
									not autofarm.autopopstar
									or not context.buffs()["Pop Star Aura"] and not context.buffs()["Tidal Surge"]
								)
							)
						then
							for k, bubble in pairs(tracked.bubbles) do
								if type(k) == "number" then
									k = bubble
								end

								if not opts.range or (opts.origin - k.Position).magnitude < opts.range then
									if not opts.ignorefield or context.getFieldAt(k.Position) then
										if opts.ignorefield then
											continue
										end

										if context.getFieldAt(k.Position) ~= context.currentField() then
											continue
										end
									end

									if not opts.avoid or not context.isPathClear(k.Position, opts.avoid) then
										bubbleDistance = context.distanceTo(k.Position, true)

										if
											canReachBubble(k, bubbleDistance)
											and (not bestTarget or bubbleDistance < bestTarget.d)
										then
											bestTarget = { d = bubbleDistance, v = k }
										end
									end
								end
							end

							if bestTarget then
								return "Bubble", bestTarget.v
							end
						end

						if autofarm.farmfires then
							scale2 = context.buffs().Flame and context.buffs().Flame.Size.Y.Scale or 0

							if scale2 < 0.85 then
								local flameKind, flameTarget = pickFlameCluster(opts, tracked)
								if flameKind then
									return flameKind, flameTarget
								end
							elseif
								not (not autofarm.autoscorchingstar or not context.buffs()["Scorching Star Aura"])
							then
								if context.cfg().autofarm.scorchingscore == 0 then
									flameClusters = {}
									bestCluster = nil

									for k, flame in pairs(tracked.flames) do
										flameIsObject = type(flame) ~= "number"

										if flameIsObject then
											k = flame
										end

										if
											(
												not flameIsObject
													and not (not k:FindFirstChild("PF") or not (k.PF.Size.Keypoints[1].Value > 1.4))
												or not (not flameIsObject or not (k.Size > 1.4))
											)
											and (not opts.range or (opts.origin - k.Position).magnitude < opts.range)
											and not (
												(not opts.ignorefield or context.getFieldAt(k.Position))
													and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
												or not (
													not opts.avoid or not context.isPathClear(k.Position, opts.avoid)
												)
											)
										then
											joinedCluster = nil

											for k2, cluster in pairs(flameClusters) do
												if (cluster[1].Position - k.Position).magnitude < 15 then
													table.insert(flameClusters[k2], k)
													joinedCluster = true
													break
												end
											end

											if not joinedCluster then
												table.insert(flameClusters, { k })
											end
										else
											tracked.flames[k] = nil
											tracked.flames[k.Position] = nil
										end
									end

									for _, cluster in pairs(flameClusters) do
										if not bestCluster or bestCluster[2] < #cluster then
											bestCluster = { cluster[1], #cluster }
										end
									end

									if bestCluster then
										return "Flame", bestCluster[1]
									end
								else
									scorchingStacks = tonumber(
										string.match(context.buffs()["Scorching Star Aura"].Text, "%d+")
									) or 0

									if scorchingStacks < context.cfg().autofarm.scorchingscore then
										flameClusters = {}
										bestCluster = nil

										for k, flame in pairs(tracked.flames) do
											flameIsObject = type(flame) ~= "number"

											if flameIsObject then
												k = flame
											end

											if
												(
													not flameIsObject
														and not (not k:FindFirstChild("PF") or not (k.PF.Size.Keypoints[1].Value > 1.4))
													or not (not flameIsObject or not (k.Size > 1.4))
												)
												and (not opts.range or (opts.origin - k.Position).magnitude < opts.range)
												and not (
													(not opts.ignorefield or context.getFieldAt(k.Position))
														and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
													or not (
														not opts.avoid
														or not context.isPathClear(k.Position, opts.avoid)
													)
												)
											then
												joinedCluster = nil

												for k2, cluster in pairs(flameClusters) do
													if (cluster[1].Position - k.Position).magnitude < 15 then
														table.insert(flameClusters[k2], k)
														joinedCluster = true
														break
													end
												end

												if not joinedCluster then
													table.insert(flameClusters, { k })
												end
											else
												tracked.flames[k] = nil
												tracked.flames[k.Position] = nil
											end
										end

										for _, cluster in pairs(flameClusters) do
											if not bestCluster or bestCluster[2] < #cluster then
												bestCluster = { cluster[1], #cluster }
											end
										end

										if bestCluster then
											return "Flame", bestCluster[1]
										end
									end
								end
							end
						elseif not (not autofarm.autoscorchingstar or not context.buffs()["Scorching Star Aura"]) then
							if context.cfg().autofarm.scorchingscore == 0 then
								local flameKind, flameTarget = pickFlameCluster(opts, tracked)
								if flameKind then
									return flameKind, flameTarget
								end
							else
								scorchingStacks = tonumber(
									string.match(context.buffs()["Scorching Star Aura"].Text, "%d+")
								) or 0

								if scorchingStacks < context.cfg().autofarm.scorchingscore then
									flameClusters = {}
									bestCluster = nil

									for k, flame in pairs(tracked.flames) do
										flameIsObject = type(flame) ~= "number"

										if flameIsObject then
											k = flame
										end

										if
											(
												not flameIsObject
													and not (not k:FindFirstChild("PF") or not (k.PF.Size.Keypoints[1].Value > 1.4))
												or not (not flameIsObject or not (k.Size > 1.4))
											)
											and (not opts.range or (opts.origin - k.Position).magnitude < opts.range)
											and not (
												(not opts.ignorefield or context.getFieldAt(k.Position))
													and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
												or not (
													not opts.avoid or not context.isPathClear(k.Position, opts.avoid)
												)
											)
										then
											joinedCluster = nil

											for k2, cluster in pairs(flameClusters) do
												if (cluster[1].Position - k.Position).magnitude < 15 then
													table.insert(flameClusters[k2], k)
													joinedCluster = true
													break
												end
											end

											if not joinedCluster then
												table.insert(flameClusters, { k })
											end
										else
											tracked.flames[k] = nil
											tracked.flames[k.Position] = nil
										end
									end

									for _, cluster in pairs(flameClusters) do
										if not bestCluster or bestCluster[2] < #cluster then
											bestCluster = { cluster[1], #cluster }
										end
									end

									if bestCluster then
										return "Flame", bestCluster[1]
									end
								end
							end
						end

						if autofarm.farmtriangulate then
							for k in pairs(tracked.triangulate) do
								if
									(not opts.range or (opts.origin - k.Position).magnitude < opts.range)
									and not (
										(not opts.ignorefield or context.getFieldAt(k.Position))
											and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
										or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
									)
								then
									return "Triangulate"
								end
							end
						end
					end

					if fallbackToken then
						return "Token", fallbackToken.v
					end

					if not opts.loot and autofarm.farmleaves then
						for k in pairs(tracked.leaves) do
							if
								(not opts.range or (opts.origin - k.Position).magnitude < opts.range)
								and not (
									(not opts.ignorefield or context.getFieldAt(k.Position))
										and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
									or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
								)
							then
								leafDistance = context.distanceTo(k.Position, true)

								if not bestTarget or leafDistance < bestTarget.d then
									bestTarget = { d = leafDistance, v = k }
								end
							end
						end

						if bestTarget then
							return "Leaf", bestTarget.v
						end
					end

					return
				end
			end

			for k in pairs(tracked.combococonuts) do
				local comboDistance

				if opts.ignorefield then
					if not context.getFieldAt(k.Position) then
						if not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid)) then
							continue
						end
						comboDistance = context.distanceTo(k.Position, true)
						if not (not bestTarget or comboDistance < bestTarget.d) then
							continue
						end
						bestTarget = { d = comboDistance, v = k }
						continue
					end
				end

				if not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField() then
					if not opts.avoid or not context.isPathClear(k.Position, opts.avoid) then
						comboDistance = context.distanceTo(k.Position, true)

						if not bestTarget or comboDistance < bestTarget.d then
							bestTarget = { d = comboDistance, v = k }
						end
					end
				end
			end

			if not bestTarget then
				return pickOrdinary(opts, tracked, autofarm, bestToken, fallbackToken, bestTarget)
			end

			local comboCoconut = bestTarget.v

			if comboamount ~= 0 then
				tracked.comboamount = {
					time = os.clock(),
					amount = comboCoconut.Name == true and comboCoconut.Points or tonumber(
						string.match(comboCoconut.GuiAttach.Gui.TextLabel.Text, "%d+")
					) or 1,
				}
			end

			return "Combo Coconut", comboCoconut
		end

		local preciseCount = 0
		local bestPrecise = nil
		local scorchingStarAura = autofarm.autoscorchingstar and context.buffs()["Scorching Star Aura"]
		local standInPrecise = context.cfg().convert.standInPrecise
			and context.localPlayer.CoreStats.Pollen.Value / context.localPlayer.CoreStats.Capacity.Value * 100
				>= context.cfg().convert.standInPreciseAt
		local precision, preciseMarkActive, preciseMarkCount, name, isPurpleMark, preciseKind, preciseDistance, precise2Kind, ownGroup, otherMark, sameGroupMark, precise2Distance, showerWalkTime, start, showerArrival, showerScore, start2, target3, now, start3, target2, now2, start4, petalDistance, target, now3, start5, duped, match, icon2, dupedDistance, coconutWalkTime, start6, coconutArrival, coconutScore, start7, bestBloom, Stem, bloomDistance

		if not autofarm.farmcombococonuts then
			if not (not standInPrecise and not autofarm.farmprecise and not autofarm.farmprecisemark) then
				precision = context.buffs().Precision
				preciseMarkActive = autofarm.farmprecisemark
					and precision
					and precision.Text.Text == "x10"
					and precision.Percent.Size.Y.Scale > 0.5
				preciseMarkCount = 0

				if scorchingStarAura then
					for k in pairs(tracked.precisemark) do
						preciseMarkCount += 1
					end

					if preciseMarkCount < 3 then
						scorchingStarAura = false
					end
				end

				if not context.state().precise then
					for k in pairs(tracked.precise) do
						preciseCount += 1
						name = k.BrickColor.Name

						if not (name == "Flint" or context.touchedMarks[k]) then
							isPurpleMark = name == "Alder"
							preciseKind = standInPrecise and "Precise Convert"
								or isPurpleMark and preciseMarkActive and not scorchingStarAura and "Precise Purple"
								or (not preciseMarkActive or scorchingStarAura) and "Precise"

							if
								(not preciseKind or preciseKind == "Precise")
								and not isPurpleMark
								and not (not preciseMarkActive or scorchingStarAura)
							then
								if not opts.avoid then
									opts.avoid = {}
								end

								opts.avoid[k] = 7
							end

							if preciseKind then
								if
									not (
										(not opts.ignorefield or context.getFieldAt(k.Position))
											and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
										or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
									)
								then
									preciseDistance = context.distanceTo(k.Position, true)

									if not bestPrecise or preciseDistance < bestPrecise.d then
										bestPrecise = { name = preciseKind, d = preciseDistance, v = k }
									end
								end
							end
						end
					end
				else
					for k, preciseMark in pairs(tracked.precise2) do
						preciseCount += 1

						if not preciseMark.Touched and not context.touchedMarks[preciseMark] then
							precise2Kind = standInPrecise and "Precise2Convert"
								or preciseMark.Mark and preciseMarkActive and not scorchingStarAura and "Precise2Purple"
								or (not preciseMarkActive or scorchingStarAura) and "Precise2"

							if precise2Kind ~= "Precise2Convert" then
								ownGroup = tracked.precisegroup[k]

								for k2, groupValue in pairs(tracked.precisegroup) do
									if ownGroup ~= groupValue then
										if not (not preciseMarkActive or scorchingStarAura) then
											otherMark = tracked.precise2[k2]

											if
												not (
													not otherMark
													or not (
														not otherMark.Mark
														and not otherMark.Touched
														and not context.touchedMarks[otherMark]
													)
												)
											then
												if not opts.avoid then
													opts.avoid = {}
												end

												opts.avoid[otherMark] = 7
											end
										end
									else
										sameGroupMark = tracked.precise2[k2]

										if
											not (
												not sameGroupMark
												or not (not sameGroupMark.Mark and sameGroupMark.Touched)
											)
										then
											precise2Kind = "Precise2All"
										end
									end
								end
							end

							if
								(not precise2Kind or precise2Kind == "Precise2")
								and not preciseMark.Mark
								and not (not preciseMarkActive or scorchingStarAura)
							then
								if not opts.avoid then
									opts.avoid = {}
								end

								opts.avoid[preciseMark] = 7
							end

							if precise2Kind then
								if
									not (
										(not opts.ignorefield or context.getFieldAt(preciseMark.Position))
											and not (not opts.ignorefield and context.getFieldAt(preciseMark.Position) == context.currentField())
										or not (
											not opts.avoid or not context.isPathClear(preciseMark.Position, opts.avoid)
										)
									)
								then
									precise2Distance = context.distanceTo(preciseMark.Position, true)

									if not bestPrecise or precise2Distance < bestPrecise.d then
										bestPrecise = { name = precise2Kind, d = precise2Distance, v = preciseMark }
									end
								end
							end
						end
					end
				end
			end

			if not opts.nowait and autofarm.farmshowers then
				for k, shower in pairs(tracked.showers) do
					showerWalkTime = context.distanceTo(k.Position, true) / context.getHumanoid().WalkSpeed
					start = k.Name == true and k.Start or shower
					showerArrival = os.time() + showerWalkTime

					if showerArrival < start + 1.9 then
						showerScore = start + showerWalkTime + (start + 1.9 - showerArrival)

						if
							(not bestTarget or showerScore < bestTarget.score)
							and not (
								(not opts.ignorefield or context.getFieldAt(k.Position))
									and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
								or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
							)
						then
							bestTarget = { v = k, score = showerScore }
						end
					end
				end

				if bestTarget then
					return "Shower", bestTarget.v
				end
			end

			if not (not bestPrecise or not (bestPrecise.name == "Precise" or not not (preciseCount > 2))) then
				return bestPrecise.name, bestPrecise.v
			end

			if not (not autofarm.farmdupedtokens and not opts.dupedtokensquest) then
				for k, smileyEntry in pairs(tracked.dupedsmiley) do
					if type(k) == "number" then
						k = smileyEntry
					end

					target3 = k.Position - Vector3.new(0, 10, 0)
					now = os.clock()
					start3 = k.Name == true and k.Start or smileyEntry
					if
						not (context.cfg().autofarm.smileytime < now - start3)
						or (not opts.ignorefield or context.getFieldAt(target3)) and not (not opts.ignorefield and context.getFieldAt(
							target3
						) == context.currentField())
						or not (not opts.avoid or not context.isPathClear(target3, opts.avoid))
					then
						continue
					end
					return "Duped Smiley", k
				end

				if not context.buffs().Bear then
					for k, bearEntry in pairs(tracked.dupedbear) do
						if type(k) == "number" then
							k = bearEntry
						end

						target2 = k.Position - Vector3.new(0, 10, 0)
						now2 = os.clock()
						start4 = k.Name == true and k.Start or bearEntry
						if
							now2 - start4 > 10
							and not (
								(not opts.ignorefield or context.getFieldAt(target2))
									and not (not opts.ignorefield and context.getFieldAt(target2) == context.currentField())
								or not (not opts.avoid or not context.isPathClear(target2, opts.avoid))
							)
						then
							return "Duped Bear", k
						end
					end
				end
			end

			if not (not autofarm.farmblooms and not autofarm.farmpetals and not opts.petals) then
				for k in pairs(tracked.petals) do
					if not context.touchedMarks[k] and (k.Name == true or not k:FindFirstChild("CollectSound")) then
						if
							(not opts.ignorefield or context.getFieldAt(k.Position))
							and (k.Name ~= true or k.ZoneName ~= context.currentFieldName())
						then
							if
								k.Name == true
								or not (
									not opts.ignorefield
									and context.getFieldAt(k.Position) == context.currentField()
								)
							then
								continue
							end
						end

						if not opts.avoid or not context.isPathClear(k.Position, opts.avoid) then
							petalDistance = context.distanceTo(k.Position, true)

							if not bestTarget or petalDistance < bestTarget.d then
								bestTarget = { d = petalDistance, v = k }
							end
						end
					end
				end

				if bestTarget then
					return "Petal", bestTarget.v
				end
			end

			if not (not autofarm.farmdupedtokens and not opts.dupedtokensquest) then
				for k, dupedtoken in pairs(tracked.dupedtokens) do
					if type(k) == "number" then
						k = dupedtoken
					end

					target = k.Position - Vector3.new(0, 10, 0)
					now3 = os.clock()
					start5 = k.Name == true and k.Start or dupedtoken.time

					if now3 - start5 > 2 then
						if not opts.dupedtokensquest then
							duped = context.tokenPriority.duped
							match = string.match
							icon2 = k.Name == true and k.Icon or dupedtoken.decal.Texture
							if not duped[match(icon2, "%d+")] then
								continue
							end
						end

						if
							not (
								(not opts.ignorefield or context.getFieldAt(target))
									and not (not opts.ignorefield and context.getFieldAt(target) == context.currentField())
								or not (not opts.avoid or not context.isPathClear(target, opts.avoid))
							)
						then
							dupedDistance = context.distanceTo(target, true)

							if not bestTarget or dupedDistance < bestTarget.d then
								bestTarget = { d = dupedDistance, v = k }
							end
						end
					end
				end

				if bestTarget then
					return "Duped", bestTarget.v
				end
			end

			if
				not (
					not autofarm.farmpuppyball
					or not (
						not context.buffs().ReindeerFetch
						or context.buffs().ReindeerFetch.Text.Text ~= "x10"
						or context.buffs().ReindeerFetch.Percent.Size.Y.Scale < 0.5
					)
				)
			then
				for k in pairs(tracked.puppyball) do
					if
						not context.touchedMarks[k]
						and not (
							(not opts.ignorefield or context.getFieldAt(k.Position))
								and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
							or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
						)
					then
						return "Puppy Ball", k
					end
				end
			end

			if
				not opts.nowait and autofarm.farmcoconuts
				or not (
					not context.cfg().convert.coconut
					or not (
						context.cfg().convert.coconutAt
						<= context.localPlayer.CoreStats.Pollen.Value
							/ context.localPlayer.CoreStats.Capacity.Value
							* 100
					)
				)
			then
				for k, coconut in pairs(tracked.coconuts) do
					coconutWalkTime = context.distanceTo(k.Position, true) / context.getHumanoid().WalkSpeed
					start6 = k.Name == true and k.Start or coconut
					coconutArrival = os.time() + coconutWalkTime

					if coconutArrival < start6 + 2.4 then
						coconutScore = start6 + coconutWalkTime + (start6 + 2.4 - coconutArrival)

						if
							(not bestTarget or coconutScore < bestTarget.score)
							and not (
								(not opts.ignorefield or context.getFieldAt(k.Position))
									and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
								or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
							)
						then
							bestTarget = { v = k, score = coconutScore }
						end
					end
				end

				if bestTarget then
					return "Coconut", bestTarget.v
				end
			end

			local lob = not view and context.pickLob(opts)
			if lob then
				return "Lob", lob
			end

			if
				not opts.blooms
				or not (
					not opts.origin
					and not opts.range
					and (not autofarm.autoscorchingstar or not context.buffs()["Scorching Star Aura"])
				)
			then
				return pickOrdinary(opts, tracked, autofarm, bestToken, fallbackToken, bestTarget)
			end

			bestBloom = nil

			for k in pairs(tracked.blooms) do
				Stem = k:FindFirstChild("Stem")

				if
					not (
						not Stem
						or (not opts.ignorefield or context.getFieldAt(Stem.Position)) and not (not opts.ignorefield and context.getFieldAt(
							Stem.Position
						) == context.currentField())
						or not (not opts.avoid or not context.isPathClear(Stem.Position, opts.avoid))
					)
				then
					bloomDistance = context.distanceTo(Stem.Position, true)

					if not bestBloom or bloomDistance < bestBloom.d then
						bestBloom = { d = bloomDistance, v = Stem }
					end
				end
			end

			if not bestBloom then
				return pickOrdinary(opts, tracked, autofarm, bestToken, fallbackToken, bestTarget)
			end

			opts.origin = bestBloom.v.Position
			opts.range = 25

			for k in pairs(tracked.tokenlink) do
				if not opts.checkheight or math.abs(k.Position.Y - context.getRootPart().Position.Y) < 6 then
					if not opts.ignorefield or context.getFieldAt(k.Position) then
						if opts.ignorefield then
							continue
						end

						if context.getFieldAt(k.Position) ~= context.currentField() then
							continue
						end
					end

					if not opts.avoid or not context.isPathClear(k.Position, opts.avoid) then
						linkDistance = context.distanceTo(k.Position, true)

						if not bestToken or linkDistance < bestToken.d then
							bestToken = { d = linkDistance, v = k }
						end
					end
				end
			end

			if bestToken then
				return "Token", bestToken.v
			end

			for k in pairs(tracked.tokens) do
				tokenIsCached = k.Name == true
				icon = tokenIsCached and k.Icon or k.FrontDecal.Texture

				if
					not (
						not opts.loot2
							and not (not autofarm.ignorehoneytokens and not opts.loot or not (icon == "rbxassetid://1472135114" or icon == "rbxassetid://2028574353"))
						or not (
							(not opts.checkheight or math.abs(k.Position.Y - context.getRootPart().Position.Y) < 6)
							and not (
								(not opts.ignorefield or context.getFieldAt(k.Position))
									and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
								or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
							)
						)
					)
				then
					tokenDistance = context.distanceTo(k.Position, true)

					if
						not opts.ignoreprio
						and (not bestToken or tokenDistance < bestToken.d)
						and not (
							(not tokenIsCached or not k.Rainbow)
							and not (
								not tokenIsCached and k:FindFirstChild("Spots")
								or not (
									(not opts.loot or not context.tokenPriority.sprout[string.match(icon, "%d+")])
									and not (
										not opts.loot and context.tokenPriority.autofarm[string.match(icon, "%d+")]
									)
								)
							)
						)
					then
						bestToken = { d = tokenDistance, v = k }
					elseif not opts.range or (opts.origin - k.Position).magnitude < opts.range then
						buffName = context.buffNames[icon]
						buffTimeLeft = nil

						if buffName then
							buffTile = context.secureCall()(context.gameApi().BuffTile, buffName)

							if buffTile then
								timerStart = buffTile.TimerStart
								timerDur = buffTile.TimerDur
								buffTimeLeft = (buffTile.TimerDur - (os.time() - timerStart)) / timerDur
							end
						end

						if
							(
								not fallbackToken
								or not (
									(
										not buffTimeLeft
										or not (not fallbackToken.timeleft or buffTimeLeft < fallbackToken.timeleft)
									) and not (not fallbackToken.timeleft and tokenDistance < fallbackToken.d)
								)
							)
							and not (
								not opts.loot
								and not opts.skipoverlap
								and not (
									not context.cfg().autofarm.farmballoons2
										and not context.cfg().autofarm.farmmarks
									or context.questTasks:check(k.Position)
								)
							)
						then
							fallbackToken = { d = tokenDistance, v = k, timeleft = buffTimeLeft }
						end
					end
				end
			end

			if bestToken then
				return "Token", bestToken.v
			end

			if not opts.loot then
				if autofarm.farmclouds then
					scale = context.buffs().Cloud and context.buffs().Cloud.Size.Y.Scale or 0

					if scale < 0.25 then
						for k in pairs(tracked.clouds) do
							if
								not (
									(not opts.ignorefield or context.getFieldAt(k.Plane.Position))
										and not (not opts.ignorefield and context.getFieldAt(k.Plane.Position) == context.currentField())
									or not (not opts.avoid or not context.isPathClear(k.Plane.Position, opts.avoid))
								)
							then
								cloudDistance = context.distanceTo(k.Plane.Position, true)

								if not bestTarget or cloudDistance < bestTarget.d then
									bestTarget = { d = cloudDistance, v = k.Plane }
								end
							end
						end

						if bestTarget then
							return "Cloud", bestTarget.v
						end
					end
				end

				if autofarm.farmfuzzbombs then
					for k in pairs(tracked.fuzzbombs) do
						if
							not (
								not k:FindFirstChild("Plane")
								or not (
									(not opts.range or (opts.origin - k.Plane.Position).magnitude < opts.range)
									and not (
										(not opts.ignorefield or context.getFieldAt(k.Plane.Position))
											and not (not opts.ignorefield and context.getFieldAt(k.Plane.Position) == context.currentField())
										or not (not opts.avoid or not context.isPathClear(k.Plane.Position, opts.avoid))
									)
								)
							)
						then
							fuzzDistance = context.distanceTo(k.Plane.Position, true)

							if not bestTarget or fuzzDistance < bestTarget.d then
								bestTarget = { d = fuzzDistance, v = k.Plane }
							end
						end
					end

					if bestTarget then
						return "Fuzz", bestTarget.v
					end
				end

				if
					not (
						not autofarm.farmbubbles
						and (
							not autofarm.autopopstar
							or not context.buffs()["Pop Star Aura"] and not context.buffs()["Tidal Surge"]
						)
					)
				then
					for k, bubble in pairs(tracked.bubbles) do
						if type(k) == "number" then
							k = bubble
						end

						if not opts.range or (opts.origin - k.Position).magnitude < opts.range then
							if not opts.ignorefield or context.getFieldAt(k.Position) then
								if opts.ignorefield then
									continue
								end

								if context.getFieldAt(k.Position) ~= context.currentField() then
									continue
								end
							end

							if not opts.avoid or not context.isPathClear(k.Position, opts.avoid) then
								bubbleDistance = context.distanceTo(k.Position, true)

								if
									canReachBubble(k, bubbleDistance)
									and (not bestTarget or bubbleDistance < bestTarget.d)
								then
									bestTarget = { d = bubbleDistance, v = k }
								end
							end
						end
					end

					if bestTarget then
						return "Bubble", bestTarget.v
					end
				end

				if autofarm.farmfires then
					scale2 = context.buffs().Flame and context.buffs().Flame.Size.Y.Scale or 0

					if scale2 < 0.85 then
						local flameKind, flameTarget = pickFlameCluster(opts, tracked)
						if flameKind then
							return flameKind, flameTarget
						end
					elseif not (not autofarm.autoscorchingstar or not context.buffs()["Scorching Star Aura"]) then
						if context.cfg().autofarm.scorchingscore == 0 then
							local flameKind, flameTarget = pickFlameCluster(opts, tracked)
							if flameKind then
								return flameKind, flameTarget
							end
						else
							scorchingStacks = tonumber(string.match(context.buffs()["Scorching Star Aura"].Text, "%d+"))
								or 0

							if scorchingStacks < context.cfg().autofarm.scorchingscore then
								local flameKind, flameTarget = pickFlameCluster(opts, tracked)
								if flameKind then
									return flameKind, flameTarget
								end
							end
						end
					end
				elseif not (not autofarm.autoscorchingstar or not context.buffs()["Scorching Star Aura"]) then
					if context.cfg().autofarm.scorchingscore == 0 then
						local flameKind, flameTarget = pickFlameCluster(opts, tracked)
						if flameKind then
							return flameKind, flameTarget
						end
					else
						scorchingStacks = tonumber(string.match(context.buffs()["Scorching Star Aura"].Text, "%d+"))
							or 0

						if scorchingStacks < context.cfg().autofarm.scorchingscore then
							local flameKind, flameTarget = pickFlameCluster(opts, tracked)
							if flameKind then
								return flameKind, flameTarget
							end
						end
					end
				end

				if autofarm.farmtriangulate then
					for k in pairs(tracked.triangulate) do
						if
							(not opts.range or (opts.origin - k.Position).magnitude < opts.range)
							and not (
								(not opts.ignorefield or context.getFieldAt(k.Position))
									and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
								or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
							)
						then
							return "Triangulate"
						end
					end
				end
			end

			if fallbackToken then
				return "Token", fallbackToken.v
			end

			if not opts.loot and autofarm.farmleaves then
				for k in pairs(tracked.leaves) do
					if
						(not opts.range or (opts.origin - k.Position).magnitude < opts.range)
						and not (
							(not opts.ignorefield or context.getFieldAt(k.Position))
								and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
							or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
						)
					then
						leafDistance = context.distanceTo(k.Position, true)

						if not bestTarget or leafDistance < bestTarget.d then
							bestTarget = { d = leafDistance, v = k }
						end
					end
				end

				if bestTarget then
					return "Leaf", bestTarget.v
				end
			end

			return
		end

		local comboamount = autofarm.comboamount
		local comboamount2 = tracked.comboamount

		if comboamount ~= 0 then
			if comboamount2 then
				local time = comboamount2.time

				if not (os.clock() - time > 30 or comboamount2.amount < comboamount) then
					if not (not standInPrecise and not autofarm.farmprecise and not autofarm.farmprecisemark) then
						precision = context.buffs().Precision
						preciseMarkActive = autofarm.farmprecisemark
							and precision
							and precision.Text.Text == "x10"
							and precision.Percent.Size.Y.Scale > 0.5
						preciseMarkCount = 0

						if scorchingStarAura then
							for k in pairs(tracked.precisemark) do
								preciseMarkCount += 1
							end

							if preciseMarkCount < 3 then
								scorchingStarAura = false
							end
						end

						if not context.state().precise then
							for k in pairs(tracked.precise) do
								preciseCount += 1
								name = k.BrickColor.Name

								if not (name == "Flint" or context.touchedMarks[k]) then
									isPurpleMark = name == "Alder"
									preciseKind = standInPrecise and "Precise Convert"
										or isPurpleMark and preciseMarkActive and not scorchingStarAura and "Precise Purple"
										or (not preciseMarkActive or scorchingStarAura) and "Precise"

									if
										(not preciseKind or preciseKind == "Precise")
										and not isPurpleMark
										and not (not preciseMarkActive or scorchingStarAura)
									then
										if not opts.avoid then
											opts.avoid = {}
										end

										opts.avoid[k] = 7
									end

									if preciseKind then
										if
											not (
												(not opts.ignorefield or context.getFieldAt(k.Position))
													and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
												or not (
													not opts.avoid or not context.isPathClear(k.Position, opts.avoid)
												)
											)
										then
											preciseDistance = context.distanceTo(k.Position, true)

											if not bestPrecise or preciseDistance < bestPrecise.d then
												bestPrecise = { name = preciseKind, d = preciseDistance, v = k }
											end
										end
									end
								end
							end
						else
							for k, preciseMark in pairs(tracked.precise2) do
								preciseCount += 1

								if not preciseMark.Touched and not context.touchedMarks[preciseMark] then
									precise2Kind = standInPrecise and "Precise2Convert"
										or preciseMark.Mark and preciseMarkActive and not scorchingStarAura and "Precise2Purple"
										or (not preciseMarkActive or scorchingStarAura) and "Precise2"

									if precise2Kind ~= "Precise2Convert" then
										ownGroup = tracked.precisegroup[k]

										for k2, groupValue in pairs(tracked.precisegroup) do
											if ownGroup ~= groupValue then
												if not (not preciseMarkActive or scorchingStarAura) then
													otherMark = tracked.precise2[k2]

													if
														not (
															not otherMark
															or not (
																not otherMark.Mark
																and not otherMark.Touched
																and not context.touchedMarks[otherMark]
															)
														)
													then
														if not opts.avoid then
															opts.avoid = {}
														end

														opts.avoid[otherMark] = 7
													end
												end
											else
												sameGroupMark = tracked.precise2[k2]

												if
													not (
														not sameGroupMark
														or not (not sameGroupMark.Mark and sameGroupMark.Touched)
													)
												then
													precise2Kind = "Precise2All"
												end
											end
										end
									end

									if
										(not precise2Kind or precise2Kind == "Precise2")
										and not preciseMark.Mark
										and not (not preciseMarkActive or scorchingStarAura)
									then
										if not opts.avoid then
											opts.avoid = {}
										end

										opts.avoid[preciseMark] = 7
									end

									if precise2Kind then
										if
											not (
												(not opts.ignorefield or context.getFieldAt(preciseMark.Position))
													and not (not opts.ignorefield and context.getFieldAt(
														preciseMark.Position
													) == context.currentField())
												or not (
													not opts.avoid
													or not context.isPathClear(preciseMark.Position, opts.avoid)
												)
											)
										then
											precise2Distance = context.distanceTo(preciseMark.Position, true)

											if not bestPrecise or precise2Distance < bestPrecise.d then
												bestPrecise =
													{ name = precise2Kind, d = precise2Distance, v = preciseMark }
											end
										end
									end
								end
							end
						end
					end

					if not opts.nowait and autofarm.farmshowers then
						for k, shower in pairs(tracked.showers) do
							showerWalkTime = context.distanceTo(k.Position, true) / context.getHumanoid().WalkSpeed
							start = k.Name == true and k.Start or shower
							showerArrival = os.time() + showerWalkTime

							if showerArrival < start + 1.9 then
								showerScore = start + showerWalkTime + (start + 1.9 - showerArrival)

								if
									(not bestTarget or showerScore < bestTarget.score)
									and not (
										(not opts.ignorefield or context.getFieldAt(k.Position))
											and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
										or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
									)
								then
									bestTarget = { v = k, score = showerScore }
								end
							end
						end

						if bestTarget then
							return "Shower", bestTarget.v
						end
					end

					if not (not bestPrecise or not (bestPrecise.name == "Precise" or not not (preciseCount > 2))) then
						return bestPrecise.name, bestPrecise.v
					end

					if not (not autofarm.farmdupedtokens and not opts.dupedtokensquest) then
						for k, smileyEntry in pairs(tracked.dupedsmiley) do
							if type(k) == "number" then
								k = smileyEntry
							end

							target3 = k.Position - Vector3.new(0, 10, 0)
							now = os.clock()
							start3 = k.Name == true and k.Start or smileyEntry
							if
								not (context.cfg().autofarm.smileytime < now - start3)
								or (not opts.ignorefield or context.getFieldAt(target3)) and not (not opts.ignorefield and context.getFieldAt(
									target3
								) == context.currentField())
								or not (not opts.avoid or not context.isPathClear(target3, opts.avoid))
							then
								continue
							end
							return "Duped Smiley", k
						end

						if not context.buffs().Bear then
							for k, bearEntry in pairs(tracked.dupedbear) do
								if type(k) == "number" then
									k = bearEntry
								end

								target2 = k.Position - Vector3.new(0, 10, 0)
								now2 = os.clock()
								start4 = k.Name == true and k.Start or bearEntry
								if
									now2 - start4 > 10
									and not (
										(not opts.ignorefield or context.getFieldAt(target2))
											and not (not opts.ignorefield and context.getFieldAt(target2) == context.currentField())
										or not (not opts.avoid or not context.isPathClear(target2, opts.avoid))
									)
								then
									return "Duped Bear", k
								end
							end
						end
					end

					if not (not autofarm.farmblooms and not autofarm.farmpetals and not opts.petals) then
						for k in pairs(tracked.petals) do
							if
								not context.touchedMarks[k] and (k.Name == true or not k:FindFirstChild("CollectSound"))
							then
								if
									(not opts.ignorefield or context.getFieldAt(k.Position))
									and (k.Name ~= true or k.ZoneName ~= context.currentFieldName())
								then
									if
										k.Name == true
										or not (
											not opts.ignorefield
											and context.getFieldAt(k.Position) == context.currentField()
										)
									then
										continue
									end
								end

								if not opts.avoid or not context.isPathClear(k.Position, opts.avoid) then
									petalDistance = context.distanceTo(k.Position, true)

									if not bestTarget or petalDistance < bestTarget.d then
										bestTarget = { d = petalDistance, v = k }
									end
								end
							end
						end

						if bestTarget then
							return "Petal", bestTarget.v
						end
					end

					if not (not autofarm.farmdupedtokens and not opts.dupedtokensquest) then
						for k, dupedtoken in pairs(tracked.dupedtokens) do
							if type(k) == "number" then
								k = dupedtoken
							end

							target = k.Position - Vector3.new(0, 10, 0)
							now3 = os.clock()
							start5 = k.Name == true and k.Start or dupedtoken.time

							if now3 - start5 > 2 then
								if not opts.dupedtokensquest then
									duped = context.tokenPriority.duped
									match = string.match
									icon2 = k.Name == true and k.Icon or dupedtoken.decal.Texture
									if not duped[match(icon2, "%d+")] then
										continue
									end
								end

								if
									not (
										(not opts.ignorefield or context.getFieldAt(target))
											and not (not opts.ignorefield and context.getFieldAt(target) == context.currentField())
										or not (not opts.avoid or not context.isPathClear(target, opts.avoid))
									)
								then
									dupedDistance = context.distanceTo(target, true)

									if not bestTarget or dupedDistance < bestTarget.d then
										bestTarget = { d = dupedDistance, v = k }
									end
								end
							end
						end

						if bestTarget then
							return "Duped", bestTarget.v
						end
					end

					if
						not (
							not autofarm.farmpuppyball
							or not (
								not context.buffs().ReindeerFetch
								or context.buffs().ReindeerFetch.Text.Text ~= "x10"
								or context.buffs().ReindeerFetch.Percent.Size.Y.Scale < 0.5
							)
						)
					then
						for k in pairs(tracked.puppyball) do
							if
								not context.touchedMarks[k]
								and not (
									(not opts.ignorefield or context.getFieldAt(k.Position))
										and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
									or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
								)
							then
								return "Puppy Ball", k
							end
						end
					end

					if
						not opts.nowait and autofarm.farmcoconuts
						or not (
							not context.cfg().convert.coconut
							or not (
								context.cfg().convert.coconutAt
								<= context.localPlayer.CoreStats.Pollen.Value
									/ context.localPlayer.CoreStats.Capacity.Value
									* 100
							)
						)
					then
						for k, coconut in pairs(tracked.coconuts) do
							coconutWalkTime = context.distanceTo(k.Position, true) / context.getHumanoid().WalkSpeed
							start6 = k.Name == true and k.Start or coconut
							coconutArrival = os.time() + coconutWalkTime

							if coconutArrival < start6 + 2.4 then
								coconutScore = start6 + coconutWalkTime + (start6 + 2.4 - coconutArrival)

								if
									(not bestTarget or coconutScore < bestTarget.score)
									and not (
										(not opts.ignorefield or context.getFieldAt(k.Position))
											and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
										or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
									)
								then
									bestTarget = { v = k, score = coconutScore }
								end
							end
						end

						if bestTarget then
							return "Coconut", bestTarget.v
						end
					end

					local lob = not view and context.pickLob(opts)
					if lob then
						return "Lob", lob
					end

					if
						not opts.blooms
						or not (
							not opts.origin
							and not opts.range
							and (not autofarm.autoscorchingstar or not context.buffs()["Scorching Star Aura"])
						)
					then
						for k in pairs(tracked.tokenlink) do
							if
								not opts.checkheight
								or math.abs(k.Position.Y - context.getRootPart().Position.Y) < 6
							then
								if not opts.ignorefield or context.getFieldAt(k.Position) then
									if opts.ignorefield then
										continue
									end

									if context.getFieldAt(k.Position) ~= context.currentField() then
										continue
									end
								end

								if not opts.avoid or not context.isPathClear(k.Position, opts.avoid) then
									linkDistance = context.distanceTo(k.Position, true)

									if not bestToken or linkDistance < bestToken.d then
										bestToken = { d = linkDistance, v = k }
									end
								end
							end
						end

						if bestToken then
							return "Token", bestToken.v
						end

						for k in pairs(tracked.tokens) do
							tokenIsCached = k.Name == true
							icon = tokenIsCached and k.Icon or k.FrontDecal.Texture

							if
								not (
									not opts.loot2
										and not (not autofarm.ignorehoneytokens and not opts.loot or not (icon == "rbxassetid://1472135114" or icon == "rbxassetid://2028574353"))
									or not (
										(
											not opts.checkheight
											or math.abs(k.Position.Y - context.getRootPart().Position.Y) < 6
										)
										and not (
											(not opts.ignorefield or context.getFieldAt(k.Position))
												and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
											or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
										)
									)
								)
							then
								tokenDistance = context.distanceTo(k.Position, true)

								if
									not opts.ignoreprio
									and (not bestToken or tokenDistance < bestToken.d)
									and not (
										(not tokenIsCached or not k.Rainbow)
										and not (
											not tokenIsCached and k:FindFirstChild("Spots")
											or not (
												(
													not opts.loot
													or not context.tokenPriority.sprout[string.match(icon, "%d+")]
												)
												and not (
													not opts.loot
													and context.tokenPriority.autofarm[string.match(icon, "%d+")]
												)
											)
										)
									)
								then
									bestToken = { d = tokenDistance, v = k }
								elseif not opts.range or (opts.origin - k.Position).magnitude < opts.range then
									buffName = context.buffNames[icon]
									buffTimeLeft = nil

									if buffName then
										buffTile = context.secureCall()(context.gameApi().BuffTile, buffName)

										if buffTile then
											timerStart = buffTile.TimerStart
											timerDur = buffTile.TimerDur
											buffTimeLeft = (buffTile.TimerDur - (os.time() - timerStart)) / timerDur
										end
									end

									if
										(
											not fallbackToken
											or not (
												(
													not buffTimeLeft
													or not (
														not fallbackToken.timeleft
														or buffTimeLeft < fallbackToken.timeleft
													)
												)
												and not (not fallbackToken.timeleft and tokenDistance < fallbackToken.d)
											)
										)
										and not (
											not opts.loot
											and not opts.skipoverlap
											and not (
												not context.cfg().autofarm.farmballoons2
													and not context.cfg().autofarm.farmmarks
												or context.questTasks:check(k.Position)
											)
										)
									then
										fallbackToken = { d = tokenDistance, v = k, timeleft = buffTimeLeft }
									end
								end
							end
						end

						if bestToken then
							return "Token", bestToken.v
						end

						if not opts.loot then
							if autofarm.farmclouds then
								scale = context.buffs().Cloud and context.buffs().Cloud.Size.Y.Scale or 0

								if scale < 0.25 then
									for k in pairs(tracked.clouds) do
										if
											not (
												(not opts.ignorefield or context.getFieldAt(k.Plane.Position))
													and not (not opts.ignorefield and context.getFieldAt(
														k.Plane.Position
													) == context.currentField())
												or not (
													not opts.avoid
													or not context.isPathClear(k.Plane.Position, opts.avoid)
												)
											)
										then
											cloudDistance = context.distanceTo(k.Plane.Position, true)

											if not bestTarget or cloudDistance < bestTarget.d then
												bestTarget = { d = cloudDistance, v = k.Plane }
											end
										end
									end

									if bestTarget then
										return "Cloud", bestTarget.v
									end
								end
							end

							if autofarm.farmfuzzbombs then
								for k in pairs(tracked.fuzzbombs) do
									if
										not (
											not k:FindFirstChild("Plane")
											or not (
												(
													not opts.range
													or (opts.origin - k.Plane.Position).magnitude < opts.range
												)
												and not (
													(not opts.ignorefield or context.getFieldAt(k.Plane.Position))
														and not (not opts.ignorefield and context.getFieldAt(
															k.Plane.Position
														) == context.currentField())
													or not (
														not opts.avoid
														or not context.isPathClear(k.Plane.Position, opts.avoid)
													)
												)
											)
										)
									then
										fuzzDistance = context.distanceTo(k.Plane.Position, true)

										if not bestTarget or fuzzDistance < bestTarget.d then
											bestTarget = { d = fuzzDistance, v = k.Plane }
										end
									end
								end

								if bestTarget then
									return "Fuzz", bestTarget.v
								end
							end

							if
								not (
									not autofarm.farmbubbles
									and (
										not autofarm.autopopstar
										or not context.buffs()["Pop Star Aura"]
											and not context.buffs()["Tidal Surge"]
									)
								)
							then
								for k, bubble in pairs(tracked.bubbles) do
									if type(k) == "number" then
										k = bubble
									end

									if not opts.range or (opts.origin - k.Position).magnitude < opts.range then
										if not opts.ignorefield or context.getFieldAt(k.Position) then
											if opts.ignorefield then
												continue
											end

											if context.getFieldAt(k.Position) ~= context.currentField() then
												continue
											end
										end

										if not opts.avoid or not context.isPathClear(k.Position, opts.avoid) then
											bubbleDistance = context.distanceTo(k.Position, true)

											if
												canReachBubble(k, bubbleDistance)
												and (not bestTarget or bubbleDistance < bestTarget.d)
											then
												bestTarget = { d = bubbleDistance, v = k }
											end
										end
									end
								end

								if bestTarget then
									return "Bubble", bestTarget.v
								end
							end

							if autofarm.farmfires then
								scale2 = context.buffs().Flame and context.buffs().Flame.Size.Y.Scale or 0

								if scale2 < 0.85 then
									flameClusters = {}
									bestCluster = nil

									for k, flame in pairs(tracked.flames) do
										flameIsObject = type(flame) ~= "number"

										if flameIsObject then
											k = flame
										end

										if
											(
												not flameIsObject
													and not (not k:FindFirstChild("PF") or not (k.PF.Size.Keypoints[1].Value > 1.4))
												or not (not flameIsObject or not (k.Size > 1.4))
											)
											and (not opts.range or (opts.origin - k.Position).magnitude < opts.range)
											and not (
												(not opts.ignorefield or context.getFieldAt(k.Position))
													and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
												or not (
													not opts.avoid or not context.isPathClear(k.Position, opts.avoid)
												)
											)
										then
											joinedCluster = nil

											for k2, cluster in pairs(flameClusters) do
												if (cluster[1].Position - k.Position).magnitude < 15 then
													table.insert(flameClusters[k2], k)
													joinedCluster = true
													break
												end
											end

											if not joinedCluster then
												table.insert(flameClusters, { k })
											end
										else
											tracked.flames[k] = nil
											tracked.flames[k.Position] = nil
										end
									end

									for _, cluster in pairs(flameClusters) do
										if not bestCluster or bestCluster[2] < #cluster then
											bestCluster = { cluster[1], #cluster }
										end
									end

									if bestCluster then
										return "Flame", bestCluster[1]
									end
								elseif
									not (not autofarm.autoscorchingstar or not context.buffs()["Scorching Star Aura"])
								then
									if context.cfg().autofarm.scorchingscore == 0 then
										flameClusters = {}
										bestCluster = nil

										for k, flame in pairs(tracked.flames) do
											flameIsObject = type(flame) ~= "number"

											if flameIsObject then
												k = flame
											end

											if
												(
													not flameIsObject
														and not (not k:FindFirstChild("PF") or not (k.PF.Size.Keypoints[1].Value > 1.4))
													or not (not flameIsObject or not (k.Size > 1.4))
												)
												and (not opts.range or (opts.origin - k.Position).magnitude < opts.range)
												and not (
													(not opts.ignorefield or context.getFieldAt(k.Position))
														and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
													or not (
														not opts.avoid
														or not context.isPathClear(k.Position, opts.avoid)
													)
												)
											then
												joinedCluster = nil

												for k2, cluster in pairs(flameClusters) do
													if (cluster[1].Position - k.Position).magnitude < 15 then
														table.insert(flameClusters[k2], k)
														joinedCluster = true
														break
													end
												end

												if not joinedCluster then
													table.insert(flameClusters, { k })
												end
											else
												tracked.flames[k] = nil
												tracked.flames[k.Position] = nil
											end
										end

										for _, cluster in pairs(flameClusters) do
											if not bestCluster or bestCluster[2] < #cluster then
												bestCluster = { cluster[1], #cluster }
											end
										end

										if bestCluster then
											return "Flame", bestCluster[1]
										end
									else
										scorchingStacks = tonumber(
											string.match(context.buffs()["Scorching Star Aura"].Text, "%d+")
										) or 0

										if scorchingStacks < context.cfg().autofarm.scorchingscore then
											flameClusters = {}
											bestCluster = nil

											for k, flame in pairs(tracked.flames) do
												flameIsObject = type(flame) ~= "number"

												if flameIsObject then
													k = flame
												end

												if
													(
														not flameIsObject
															and not (not k:FindFirstChild("PF") or not (k.PF.Size.Keypoints[1].Value > 1.4))
														or not (not flameIsObject or not (k.Size > 1.4))
													)
													and (not opts.range or (opts.origin - k.Position).magnitude < opts.range)
													and not (
														(not opts.ignorefield or context.getFieldAt(k.Position))
															and not (not opts.ignorefield and context.getFieldAt(
																k.Position
															) == context.currentField())
														or not (
															not opts.avoid
															or not context.isPathClear(k.Position, opts.avoid)
														)
													)
												then
													joinedCluster = nil

													for k2, cluster in pairs(flameClusters) do
														if (cluster[1].Position - k.Position).magnitude < 15 then
															table.insert(flameClusters[k2], k)
															joinedCluster = true
															break
														end
													end

													if not joinedCluster then
														table.insert(flameClusters, { k })
													end
												else
													tracked.flames[k] = nil
													tracked.flames[k.Position] = nil
												end
											end

											for _, cluster in pairs(flameClusters) do
												if not bestCluster or bestCluster[2] < #cluster then
													bestCluster = { cluster[1], #cluster }
												end
											end

											if bestCluster then
												return "Flame", bestCluster[1]
											end
										end
									end
								end
							elseif
								not (not autofarm.autoscorchingstar or not context.buffs()["Scorching Star Aura"])
							then
								if context.cfg().autofarm.scorchingscore == 0 then
									flameClusters = {}
									bestCluster = nil

									for k, flame in pairs(tracked.flames) do
										flameIsObject = type(flame) ~= "number"

										if flameIsObject then
											k = flame
										end

										if
											(
												not flameIsObject
													and not (not k:FindFirstChild("PF") or not (k.PF.Size.Keypoints[1].Value > 1.4))
												or not (not flameIsObject or not (k.Size > 1.4))
											)
											and (not opts.range or (opts.origin - k.Position).magnitude < opts.range)
											and not (
												(not opts.ignorefield or context.getFieldAt(k.Position))
													and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
												or not (
													not opts.avoid or not context.isPathClear(k.Position, opts.avoid)
												)
											)
										then
											joinedCluster = nil

											for k2, cluster in pairs(flameClusters) do
												if (cluster[1].Position - k.Position).magnitude < 15 then
													table.insert(flameClusters[k2], k)
													joinedCluster = true
													break
												end
											end

											if not joinedCluster then
												table.insert(flameClusters, { k })
											end
										else
											tracked.flames[k] = nil
											tracked.flames[k.Position] = nil
										end
									end

									for _, cluster in pairs(flameClusters) do
										if not bestCluster or bestCluster[2] < #cluster then
											bestCluster = { cluster[1], #cluster }
										end
									end

									if bestCluster then
										return "Flame", bestCluster[1]
									end
								else
									scorchingStacks = tonumber(
										string.match(context.buffs()["Scorching Star Aura"].Text, "%d+")
									) or 0

									if scorchingStacks < context.cfg().autofarm.scorchingscore then
										flameClusters = {}
										bestCluster = nil

										for k, flame in pairs(tracked.flames) do
											flameIsObject = type(flame) ~= "number"

											if flameIsObject then
												k = flame
											end

											if
												(
													not flameIsObject
														and not (not k:FindFirstChild("PF") or not (k.PF.Size.Keypoints[1].Value > 1.4))
													or not (not flameIsObject or not (k.Size > 1.4))
												)
												and (not opts.range or (opts.origin - k.Position).magnitude < opts.range)
												and not (
													(not opts.ignorefield or context.getFieldAt(k.Position))
														and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
													or not (
														not opts.avoid
														or not context.isPathClear(k.Position, opts.avoid)
													)
												)
											then
												joinedCluster = nil

												for k2, cluster in pairs(flameClusters) do
													if (cluster[1].Position - k.Position).magnitude < 15 then
														table.insert(flameClusters[k2], k)
														joinedCluster = true
														break
													end
												end

												if not joinedCluster then
													table.insert(flameClusters, { k })
												end
											else
												tracked.flames[k] = nil
												tracked.flames[k.Position] = nil
											end
										end

										for _, cluster in pairs(flameClusters) do
											if not bestCluster or bestCluster[2] < #cluster then
												bestCluster = { cluster[1], #cluster }
											end
										end

										if bestCluster then
											return "Flame", bestCluster[1]
										end
									end
								end
							end

							if autofarm.farmtriangulate then
								for k in pairs(tracked.triangulate) do
									if
										(not opts.range or (opts.origin - k.Position).magnitude < opts.range)
										and not (
											(not opts.ignorefield or context.getFieldAt(k.Position))
												and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
											or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
										)
									then
										return "Triangulate"
									end
								end
							end
						end

						if fallbackToken then
							return "Token", fallbackToken.v
						end

						if not opts.loot and autofarm.farmleaves then
							for k in pairs(tracked.leaves) do
								if
									(not opts.range or (opts.origin - k.Position).magnitude < opts.range)
									and not (
										(not opts.ignorefield or context.getFieldAt(k.Position))
											and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
										or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
									)
								then
									leafDistance = context.distanceTo(k.Position, true)

									if not bestTarget or leafDistance < bestTarget.d then
										bestTarget = { d = leafDistance, v = k }
									end
								end
							end

							if bestTarget then
								return "Leaf", bestTarget.v
							end
						end

						return
					end

					bestBloom = nil

					for k in pairs(tracked.blooms) do
						Stem = k:FindFirstChild("Stem")

						if
							not (
								not Stem
								or (not opts.ignorefield or context.getFieldAt(Stem.Position)) and not (not opts.ignorefield and context.getFieldAt(
									Stem.Position
								) == context.currentField())
								or not (not opts.avoid or not context.isPathClear(Stem.Position, opts.avoid))
							)
						then
							bloomDistance = context.distanceTo(Stem.Position, true)

							if not bestBloom or bloomDistance < bestBloom.d then
								bestBloom = { d = bloomDistance, v = Stem }
							end
						end
					end

					if not bestBloom then
						for k in pairs(tracked.tokenlink) do
							if
								not opts.checkheight
								or math.abs(k.Position.Y - context.getRootPart().Position.Y) < 6
							then
								if not opts.ignorefield or context.getFieldAt(k.Position) then
									if opts.ignorefield then
										continue
									end

									if context.getFieldAt(k.Position) ~= context.currentField() then
										continue
									end
								end

								if not opts.avoid or not context.isPathClear(k.Position, opts.avoid) then
									linkDistance = context.distanceTo(k.Position, true)

									if not bestToken or linkDistance < bestToken.d then
										bestToken = { d = linkDistance, v = k }
									end
								end
							end
						end

						if bestToken then
							return "Token", bestToken.v
						end

						for k in pairs(tracked.tokens) do
							tokenIsCached = k.Name == true
							icon = tokenIsCached and k.Icon or k.FrontDecal.Texture

							if
								not (
									not opts.loot2
										and not (not autofarm.ignorehoneytokens and not opts.loot or not (icon == "rbxassetid://1472135114" or icon == "rbxassetid://2028574353"))
									or not (
										(
											not opts.checkheight
											or math.abs(k.Position.Y - context.getRootPart().Position.Y) < 6
										)
										and not (
											(not opts.ignorefield or context.getFieldAt(k.Position))
												and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
											or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
										)
									)
								)
							then
								tokenDistance = context.distanceTo(k.Position, true)

								if
									not opts.ignoreprio
									and (not bestToken or tokenDistance < bestToken.d)
									and not (
										(not tokenIsCached or not k.Rainbow)
										and not (
											not tokenIsCached and k:FindFirstChild("Spots")
											or not (
												(
													not opts.loot
													or not context.tokenPriority.sprout[string.match(icon, "%d+")]
												)
												and not (
													not opts.loot
													and context.tokenPriority.autofarm[string.match(icon, "%d+")]
												)
											)
										)
									)
								then
									bestToken = { d = tokenDistance, v = k }
								elseif not opts.range or (opts.origin - k.Position).magnitude < opts.range then
									buffName = context.buffNames[icon]
									buffTimeLeft = nil

									if buffName then
										buffTile = context.secureCall()(context.gameApi().BuffTile, buffName)

										if buffTile then
											timerStart = buffTile.TimerStart
											timerDur = buffTile.TimerDur
											buffTimeLeft = (buffTile.TimerDur - (os.time() - timerStart)) / timerDur
										end
									end

									if
										(
											not fallbackToken
											or not (
												(
													not buffTimeLeft
													or not (
														not fallbackToken.timeleft
														or buffTimeLeft < fallbackToken.timeleft
													)
												)
												and not (not fallbackToken.timeleft and tokenDistance < fallbackToken.d)
											)
										)
										and not (
											not opts.loot
											and not opts.skipoverlap
											and not (
												not context.cfg().autofarm.farmballoons2
													and not context.cfg().autofarm.farmmarks
												or context.questTasks:check(k.Position)
											)
										)
									then
										fallbackToken = { d = tokenDistance, v = k, timeleft = buffTimeLeft }
									end
								end
							end
						end

						if bestToken then
							return "Token", bestToken.v
						end

						if not opts.loot then
							if autofarm.farmclouds then
								scale = context.buffs().Cloud and context.buffs().Cloud.Size.Y.Scale or 0

								if scale < 0.25 then
									for k in pairs(tracked.clouds) do
										if
											not (
												(not opts.ignorefield or context.getFieldAt(k.Plane.Position))
													and not (not opts.ignorefield and context.getFieldAt(
														k.Plane.Position
													) == context.currentField())
												or not (
													not opts.avoid
													or not context.isPathClear(k.Plane.Position, opts.avoid)
												)
											)
										then
											cloudDistance = context.distanceTo(k.Plane.Position, true)

											if not bestTarget or cloudDistance < bestTarget.d then
												bestTarget = { d = cloudDistance, v = k.Plane }
											end
										end
									end

									if bestTarget then
										return "Cloud", bestTarget.v
									end
								end
							end

							if autofarm.farmfuzzbombs then
								for k in pairs(tracked.fuzzbombs) do
									if
										not (
											not k:FindFirstChild("Plane")
											or not (
												(
													not opts.range
													or (opts.origin - k.Plane.Position).magnitude < opts.range
												)
												and not (
													(not opts.ignorefield or context.getFieldAt(k.Plane.Position))
														and not (not opts.ignorefield and context.getFieldAt(
															k.Plane.Position
														) == context.currentField())
													or not (
														not opts.avoid
														or not context.isPathClear(k.Plane.Position, opts.avoid)
													)
												)
											)
										)
									then
										fuzzDistance = context.distanceTo(k.Plane.Position, true)

										if not bestTarget or fuzzDistance < bestTarget.d then
											bestTarget = { d = fuzzDistance, v = k.Plane }
										end
									end
								end

								if bestTarget then
									return "Fuzz", bestTarget.v
								end
							end

							if
								not (
									not autofarm.farmbubbles
									and (
										not autofarm.autopopstar
										or not context.buffs()["Pop Star Aura"]
											and not context.buffs()["Tidal Surge"]
									)
								)
							then
								for k, bubble in pairs(tracked.bubbles) do
									if type(k) == "number" then
										k = bubble
									end

									if not opts.range or (opts.origin - k.Position).magnitude < opts.range then
										if not opts.ignorefield or context.getFieldAt(k.Position) then
											if opts.ignorefield then
												continue
											end

											if context.getFieldAt(k.Position) ~= context.currentField() then
												continue
											end
										end

										if not opts.avoid or not context.isPathClear(k.Position, opts.avoid) then
											bubbleDistance = context.distanceTo(k.Position, true)

											if
												canReachBubble(k, bubbleDistance)
												and (not bestTarget or bubbleDistance < bestTarget.d)
											then
												bestTarget = { d = bubbleDistance, v = k }
											end
										end
									end
								end

								if bestTarget then
									return "Bubble", bestTarget.v
								end
							end

							if autofarm.farmfires then
								scale2 = context.buffs().Flame and context.buffs().Flame.Size.Y.Scale or 0

								if scale2 < 0.85 then
									flameClusters = {}
									bestCluster = nil

									for k, flame in pairs(tracked.flames) do
										flameIsObject = type(flame) ~= "number"

										if flameIsObject then
											k = flame
										end

										if
											(
												not flameIsObject
													and not (not k:FindFirstChild("PF") or not (k.PF.Size.Keypoints[1].Value > 1.4))
												or not (not flameIsObject or not (k.Size > 1.4))
											)
											and (not opts.range or (opts.origin - k.Position).magnitude < opts.range)
											and not (
												(not opts.ignorefield or context.getFieldAt(k.Position))
													and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
												or not (
													not opts.avoid or not context.isPathClear(k.Position, opts.avoid)
												)
											)
										then
											joinedCluster = nil

											for k2, cluster in pairs(flameClusters) do
												if (cluster[1].Position - k.Position).magnitude < 15 then
													table.insert(flameClusters[k2], k)
													joinedCluster = true
													break
												end
											end

											if not joinedCluster then
												table.insert(flameClusters, { k })
											end
										else
											tracked.flames[k] = nil
											tracked.flames[k.Position] = nil
										end
									end

									for _, cluster in pairs(flameClusters) do
										if not bestCluster or bestCluster[2] < #cluster then
											bestCluster = { cluster[1], #cluster }
										end
									end

									if bestCluster then
										return "Flame", bestCluster[1]
									end
								elseif
									not (not autofarm.autoscorchingstar or not context.buffs()["Scorching Star Aura"])
								then
									if context.cfg().autofarm.scorchingscore == 0 then
										flameClusters = {}
										bestCluster = nil

										for k, flame in pairs(tracked.flames) do
											flameIsObject = type(flame) ~= "number"

											if flameIsObject then
												k = flame
											end

											if
												(
													not flameIsObject
														and not (not k:FindFirstChild("PF") or not (k.PF.Size.Keypoints[1].Value > 1.4))
													or not (not flameIsObject or not (k.Size > 1.4))
												)
												and (not opts.range or (opts.origin - k.Position).magnitude < opts.range)
												and not (
													(not opts.ignorefield or context.getFieldAt(k.Position))
														and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
													or not (
														not opts.avoid
														or not context.isPathClear(k.Position, opts.avoid)
													)
												)
											then
												joinedCluster = nil

												for k2, cluster in pairs(flameClusters) do
													if (cluster[1].Position - k.Position).magnitude < 15 then
														table.insert(flameClusters[k2], k)
														joinedCluster = true
														break
													end
												end

												if not joinedCluster then
													table.insert(flameClusters, { k })
												end
											else
												tracked.flames[k] = nil
												tracked.flames[k.Position] = nil
											end
										end

										for _, cluster in pairs(flameClusters) do
											if not bestCluster or bestCluster[2] < #cluster then
												bestCluster = { cluster[1], #cluster }
											end
										end

										if bestCluster then
											return "Flame", bestCluster[1]
										end
									else
										scorchingStacks = tonumber(
											string.match(context.buffs()["Scorching Star Aura"].Text, "%d+")
										) or 0

										if scorchingStacks < context.cfg().autofarm.scorchingscore then
											flameClusters = {}
											bestCluster = nil

											for k, flame in pairs(tracked.flames) do
												flameIsObject = type(flame) ~= "number"

												if flameIsObject then
													k = flame
												end

												if
													(
														not flameIsObject
															and not (not k:FindFirstChild("PF") or not (k.PF.Size.Keypoints[1].Value > 1.4))
														or not (not flameIsObject or not (k.Size > 1.4))
													)
													and (not opts.range or (opts.origin - k.Position).magnitude < opts.range)
													and not (
														(not opts.ignorefield or context.getFieldAt(k.Position))
															and not (not opts.ignorefield and context.getFieldAt(
																k.Position
															) == context.currentField())
														or not (
															not opts.avoid
															or not context.isPathClear(k.Position, opts.avoid)
														)
													)
												then
													joinedCluster = nil

													for k2, cluster in pairs(flameClusters) do
														if (cluster[1].Position - k.Position).magnitude < 15 then
															table.insert(flameClusters[k2], k)
															joinedCluster = true
															break
														end
													end

													if not joinedCluster then
														table.insert(flameClusters, { k })
													end
												else
													tracked.flames[k] = nil
													tracked.flames[k.Position] = nil
												end
											end

											for _, cluster in pairs(flameClusters) do
												if not bestCluster or bestCluster[2] < #cluster then
													bestCluster = { cluster[1], #cluster }
												end
											end

											if bestCluster then
												return "Flame", bestCluster[1]
											end
										end
									end
								end
							elseif
								not (not autofarm.autoscorchingstar or not context.buffs()["Scorching Star Aura"])
							then
								if context.cfg().autofarm.scorchingscore == 0 then
									flameClusters = {}
									bestCluster = nil

									for k, flame in pairs(tracked.flames) do
										flameIsObject = type(flame) ~= "number"

										if flameIsObject then
											k = flame
										end

										if
											(
												not flameIsObject
													and not (not k:FindFirstChild("PF") or not (k.PF.Size.Keypoints[1].Value > 1.4))
												or not (not flameIsObject or not (k.Size > 1.4))
											)
											and (not opts.range or (opts.origin - k.Position).magnitude < opts.range)
											and not (
												(not opts.ignorefield or context.getFieldAt(k.Position))
													and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
												or not (
													not opts.avoid or not context.isPathClear(k.Position, opts.avoid)
												)
											)
										then
											joinedCluster = nil

											for k2, cluster in pairs(flameClusters) do
												if (cluster[1].Position - k.Position).magnitude < 15 then
													table.insert(flameClusters[k2], k)
													joinedCluster = true
													break
												end
											end

											if not joinedCluster then
												table.insert(flameClusters, { k })
											end
										else
											tracked.flames[k] = nil
											tracked.flames[k.Position] = nil
										end
									end

									for _, cluster in pairs(flameClusters) do
										if not bestCluster or bestCluster[2] < #cluster then
											bestCluster = { cluster[1], #cluster }
										end
									end

									if bestCluster then
										return "Flame", bestCluster[1]
									end
								else
									scorchingStacks = tonumber(
										string.match(context.buffs()["Scorching Star Aura"].Text, "%d+")
									) or 0

									if scorchingStacks < context.cfg().autofarm.scorchingscore then
										flameClusters = {}
										bestCluster = nil

										for k, flame in pairs(tracked.flames) do
											flameIsObject = type(flame) ~= "number"

											if flameIsObject then
												k = flame
											end

											if
												(
													not flameIsObject
														and not (not k:FindFirstChild("PF") or not (k.PF.Size.Keypoints[1].Value > 1.4))
													or not (not flameIsObject or not (k.Size > 1.4))
												)
												and (not opts.range or (opts.origin - k.Position).magnitude < opts.range)
												and not (
													(not opts.ignorefield or context.getFieldAt(k.Position))
														and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
													or not (
														not opts.avoid
														or not context.isPathClear(k.Position, opts.avoid)
													)
												)
											then
												joinedCluster = nil

												for k2, cluster in pairs(flameClusters) do
													if (cluster[1].Position - k.Position).magnitude < 15 then
														table.insert(flameClusters[k2], k)
														joinedCluster = true
														break
													end
												end

												if not joinedCluster then
													table.insert(flameClusters, { k })
												end
											else
												tracked.flames[k] = nil
												tracked.flames[k.Position] = nil
											end
										end

										for _, cluster in pairs(flameClusters) do
											if not bestCluster or bestCluster[2] < #cluster then
												bestCluster = { cluster[1], #cluster }
											end
										end

										if bestCluster then
											return "Flame", bestCluster[1]
										end
									end
								end
							end

							if autofarm.farmtriangulate then
								for k in pairs(tracked.triangulate) do
									if
										(not opts.range or (opts.origin - k.Position).magnitude < opts.range)
										and not (
											(not opts.ignorefield or context.getFieldAt(k.Position))
												and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
											or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
										)
									then
										return "Triangulate"
									end
								end
							end
						end

						if fallbackToken then
							return "Token", fallbackToken.v
						end

						if not opts.loot and autofarm.farmleaves then
							for k in pairs(tracked.leaves) do
								if
									(not opts.range or (opts.origin - k.Position).magnitude < opts.range)
									and not (
										(not opts.ignorefield or context.getFieldAt(k.Position))
											and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
										or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
									)
								then
									leafDistance = context.distanceTo(k.Position, true)

									if not bestTarget or leafDistance < bestTarget.d then
										bestTarget = { d = leafDistance, v = k }
									end
								end
							end

							if bestTarget then
								return "Leaf", bestTarget.v
							end
						end

						return
					end

					opts.origin = bestBloom.v.Position
					opts.range = 25

					for k in pairs(tracked.tokenlink) do
						if not opts.checkheight or math.abs(k.Position.Y - context.getRootPart().Position.Y) < 6 then
							if not opts.ignorefield or context.getFieldAt(k.Position) then
								if opts.ignorefield then
									continue
								end

								if context.getFieldAt(k.Position) ~= context.currentField() then
									continue
								end
							end

							if not opts.avoid or not context.isPathClear(k.Position, opts.avoid) then
								linkDistance = context.distanceTo(k.Position, true)

								if not bestToken or linkDistance < bestToken.d then
									bestToken = { d = linkDistance, v = k }
								end
							end
						end
					end

					if bestToken then
						return "Token", bestToken.v
					end

					for k in pairs(tracked.tokens) do
						tokenIsCached = k.Name == true
						icon = tokenIsCached and k.Icon or k.FrontDecal.Texture

						if
							not (
								not opts.loot2
									and not (not autofarm.ignorehoneytokens and not opts.loot or not (icon == "rbxassetid://1472135114" or icon == "rbxassetid://2028574353"))
								or not (
									(
										not opts.checkheight
										or math.abs(k.Position.Y - context.getRootPart().Position.Y) < 6
									)
									and not (
										(not opts.ignorefield or context.getFieldAt(k.Position))
											and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
										or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
									)
								)
							)
						then
							tokenDistance = context.distanceTo(k.Position, true)

							if
								not opts.ignoreprio
								and (not bestToken or tokenDistance < bestToken.d)
								and not (
									(not tokenIsCached or not k.Rainbow)
									and not (
										not tokenIsCached and k:FindFirstChild("Spots")
										or not (
											(
												not opts.loot
												or not context.tokenPriority.sprout[string.match(icon, "%d+")]
											)
											and not (
												not opts.loot
												and context.tokenPriority.autofarm[string.match(icon, "%d+")]
											)
										)
									)
								)
							then
								bestToken = { d = tokenDistance, v = k }
							elseif not opts.range or (opts.origin - k.Position).magnitude < opts.range then
								buffName = context.buffNames[icon]
								buffTimeLeft = nil

								if buffName then
									buffTile = context.secureCall()(context.gameApi().BuffTile, buffName)

									if buffTile then
										timerStart = buffTile.TimerStart
										timerDur = buffTile.TimerDur
										buffTimeLeft = (buffTile.TimerDur - (os.time() - timerStart)) / timerDur
									end
								end

								if
									(
										not fallbackToken
										or not (
											(
												not buffTimeLeft
												or not (
													not fallbackToken.timeleft
													or buffTimeLeft < fallbackToken.timeleft
												)
											)
											and not (not fallbackToken.timeleft and tokenDistance < fallbackToken.d)
										)
									)
									and not (
										not opts.loot
										and not opts.skipoverlap
										and not (
											not context.cfg().autofarm.farmballoons2
												and not context.cfg().autofarm.farmmarks
											or context.questTasks:check(k.Position)
										)
									)
								then
									fallbackToken = { d = tokenDistance, v = k, timeleft = buffTimeLeft }
								end
							end
						end
					end

					if bestToken then
						return "Token", bestToken.v
					end

					if not opts.loot then
						if autofarm.farmclouds then
							scale = context.buffs().Cloud and context.buffs().Cloud.Size.Y.Scale or 0

							if scale < 0.25 then
								for k in pairs(tracked.clouds) do
									if
										not (
											(not opts.ignorefield or context.getFieldAt(k.Plane.Position))
												and not (not opts.ignorefield and context.getFieldAt(k.Plane.Position) == context.currentField())
											or not (
												not opts.avoid or not context.isPathClear(k.Plane.Position, opts.avoid)
											)
										)
									then
										cloudDistance = context.distanceTo(k.Plane.Position, true)

										if not bestTarget or cloudDistance < bestTarget.d then
											bestTarget = { d = cloudDistance, v = k.Plane }
										end
									end
								end

								if bestTarget then
									return "Cloud", bestTarget.v
								end
							end
						end

						if autofarm.farmfuzzbombs then
							for k in pairs(tracked.fuzzbombs) do
								if
									not (
										not k:FindFirstChild("Plane")
										or not (
											(not opts.range or (opts.origin - k.Plane.Position).magnitude < opts.range)
											and not (
												(not opts.ignorefield or context.getFieldAt(k.Plane.Position))
													and not (not opts.ignorefield and context.getFieldAt(
														k.Plane.Position
													) == context.currentField())
												or not (
													not opts.avoid
													or not context.isPathClear(k.Plane.Position, opts.avoid)
												)
											)
										)
									)
								then
									fuzzDistance = context.distanceTo(k.Plane.Position, true)

									if not bestTarget or fuzzDistance < bestTarget.d then
										bestTarget = { d = fuzzDistance, v = k.Plane }
									end
								end
							end

							if bestTarget then
								return "Fuzz", bestTarget.v
							end
						end

						if
							not (
								not autofarm.farmbubbles
								and (
									not autofarm.autopopstar
									or not context.buffs()["Pop Star Aura"] and not context.buffs()["Tidal Surge"]
								)
							)
						then
							for k, bubble in pairs(tracked.bubbles) do
								if type(k) == "number" then
									k = bubble
								end

								if not opts.range or (opts.origin - k.Position).magnitude < opts.range then
									if not opts.ignorefield or context.getFieldAt(k.Position) then
										if opts.ignorefield then
											continue
										end

										if context.getFieldAt(k.Position) ~= context.currentField() then
											continue
										end
									end

									if not opts.avoid or not context.isPathClear(k.Position, opts.avoid) then
										bubbleDistance = context.distanceTo(k.Position, true)

										if
											canReachBubble(k, bubbleDistance)
											and (not bestTarget or bubbleDistance < bestTarget.d)
										then
											bestTarget = { d = bubbleDistance, v = k }
										end
									end
								end
							end

							if bestTarget then
								return "Bubble", bestTarget.v
							end
						end

						if autofarm.farmfires then
							scale2 = context.buffs().Flame and context.buffs().Flame.Size.Y.Scale or 0

							if scale2 < 0.85 then
								local flameKind, flameTarget = pickFlameCluster(opts, tracked)
								if flameKind then
									return flameKind, flameTarget
								end
							elseif
								not (not autofarm.autoscorchingstar or not context.buffs()["Scorching Star Aura"])
							then
								if context.cfg().autofarm.scorchingscore == 0 then
									flameClusters = {}
									bestCluster = nil

									for k, flame in pairs(tracked.flames) do
										flameIsObject = type(flame) ~= "number"

										if flameIsObject then
											k = flame
										end

										if
											(
												not flameIsObject
													and not (not k:FindFirstChild("PF") or not (k.PF.Size.Keypoints[1].Value > 1.4))
												or not (not flameIsObject or not (k.Size > 1.4))
											)
											and (not opts.range or (opts.origin - k.Position).magnitude < opts.range)
											and not (
												(not opts.ignorefield or context.getFieldAt(k.Position))
													and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
												or not (
													not opts.avoid or not context.isPathClear(k.Position, opts.avoid)
												)
											)
										then
											joinedCluster = nil

											for k2, cluster in pairs(flameClusters) do
												if (cluster[1].Position - k.Position).magnitude < 15 then
													table.insert(flameClusters[k2], k)
													joinedCluster = true
													break
												end
											end

											if not joinedCluster then
												table.insert(flameClusters, { k })
											end
										else
											tracked.flames[k] = nil
											tracked.flames[k.Position] = nil
										end
									end

									for _, cluster in pairs(flameClusters) do
										if not bestCluster or bestCluster[2] < #cluster then
											bestCluster = { cluster[1], #cluster }
										end
									end

									if bestCluster then
										return "Flame", bestCluster[1]
									end
								else
									scorchingStacks = tonumber(
										string.match(context.buffs()["Scorching Star Aura"].Text, "%d+")
									) or 0

									if scorchingStacks < context.cfg().autofarm.scorchingscore then
										flameClusters = {}
										bestCluster = nil

										for k, flame in pairs(tracked.flames) do
											flameIsObject = type(flame) ~= "number"

											if flameIsObject then
												k = flame
											end

											if
												(
													not flameIsObject
														and not (not k:FindFirstChild("PF") or not (k.PF.Size.Keypoints[1].Value > 1.4))
													or not (not flameIsObject or not (k.Size > 1.4))
												)
												and (not opts.range or (opts.origin - k.Position).magnitude < opts.range)
												and not (
													(not opts.ignorefield or context.getFieldAt(k.Position))
														and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
													or not (
														not opts.avoid
														or not context.isPathClear(k.Position, opts.avoid)
													)
												)
											then
												joinedCluster = nil

												for k2, cluster in pairs(flameClusters) do
													if (cluster[1].Position - k.Position).magnitude < 15 then
														table.insert(flameClusters[k2], k)
														joinedCluster = true
														break
													end
												end

												if not joinedCluster then
													table.insert(flameClusters, { k })
												end
											else
												tracked.flames[k] = nil
												tracked.flames[k.Position] = nil
											end
										end

										for _, cluster in pairs(flameClusters) do
											if not bestCluster or bestCluster[2] < #cluster then
												bestCluster = { cluster[1], #cluster }
											end
										end

										if bestCluster then
											return "Flame", bestCluster[1]
										end
									end
								end
							end
						elseif not (not autofarm.autoscorchingstar or not context.buffs()["Scorching Star Aura"]) then
							if context.cfg().autofarm.scorchingscore == 0 then
								local flameKind, flameTarget = pickFlameCluster(opts, tracked)
								if flameKind then
									return flameKind, flameTarget
								end
							else
								scorchingStacks = tonumber(
									string.match(context.buffs()["Scorching Star Aura"].Text, "%d+")
								) or 0

								if scorchingStacks < context.cfg().autofarm.scorchingscore then
									flameClusters = {}
									bestCluster = nil

									for k, flame in pairs(tracked.flames) do
										flameIsObject = type(flame) ~= "number"

										if flameIsObject then
											k = flame
										end

										if
											(
												not flameIsObject
													and not (not k:FindFirstChild("PF") or not (k.PF.Size.Keypoints[1].Value > 1.4))
												or not (not flameIsObject or not (k.Size > 1.4))
											)
											and (not opts.range or (opts.origin - k.Position).magnitude < opts.range)
											and not (
												(not opts.ignorefield or context.getFieldAt(k.Position))
													and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
												or not (
													not opts.avoid or not context.isPathClear(k.Position, opts.avoid)
												)
											)
										then
											joinedCluster = nil

											for k2, cluster in pairs(flameClusters) do
												if (cluster[1].Position - k.Position).magnitude < 15 then
													table.insert(flameClusters[k2], k)
													joinedCluster = true
													break
												end
											end

											if not joinedCluster then
												table.insert(flameClusters, { k })
											end
										else
											tracked.flames[k] = nil
											tracked.flames[k.Position] = nil
										end
									end

									for _, cluster in pairs(flameClusters) do
										if not bestCluster or bestCluster[2] < #cluster then
											bestCluster = { cluster[1], #cluster }
										end
									end

									if bestCluster then
										return "Flame", bestCluster[1]
									end
								end
							end
						end

						if autofarm.farmtriangulate then
							for k in pairs(tracked.triangulate) do
								if
									(not opts.range or (opts.origin - k.Position).magnitude < opts.range)
									and not (
										(not opts.ignorefield or context.getFieldAt(k.Position))
											and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
										or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
									)
								then
									return "Triangulate"
								end
							end
						end
					end

					if fallbackToken then
						return "Token", fallbackToken.v
					end

					if not opts.loot and autofarm.farmleaves then
						for k in pairs(tracked.leaves) do
							if
								(not opts.range or (opts.origin - k.Position).magnitude < opts.range)
								and not (
									(not opts.ignorefield or context.getFieldAt(k.Position))
										and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
									or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
								)
							then
								leafDistance = context.distanceTo(k.Position, true)

								if not bestTarget or leafDistance < bestTarget.d then
									bestTarget = { d = leafDistance, v = k }
								end
							end
						end

						if bestTarget then
							return "Leaf", bestTarget.v
						end
					end

					return
				end
			end
		end

		for k in pairs(tracked.combococonuts) do
			if
				not (
					(not opts.ignorefield or context.getFieldAt(k.Position))
						and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
					or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
				)
			then
				local distance = context.distanceTo(k.Position, true)

				if not bestTarget or distance < bestTarget.d then
					bestTarget = { d = distance, v = k }
				end
			end
		end

		if bestTarget then
			local comboCoconut = bestTarget.v

			if comboamount ~= 0 then
				tracked.comboamount = {
					time = os.clock(),
					amount = comboCoconut.Name == true and comboCoconut.Points or tonumber(
						string.match(comboCoconut.GuiAttach.Gui.TextLabel.Text, "%d+")
					) or 1,
				}
			end

			return "Combo Coconut", comboCoconut
		end

		if not (not standInPrecise and not autofarm.farmprecise and not autofarm.farmprecisemark) then
			precision = context.buffs().Precision
			preciseMarkActive = autofarm.farmprecisemark
				and precision
				and precision.Text.Text == "x10"
				and precision.Percent.Size.Y.Scale > 0.5
			preciseMarkCount = 0

			if scorchingStarAura then
				for k in pairs(tracked.precisemark) do
					preciseMarkCount += 1
				end

				if preciseMarkCount < 3 then
					scorchingStarAura = false
				end
			end

			if not context.state().precise then
				for k in pairs(tracked.precise) do
					preciseCount += 1
					name = k.BrickColor.Name

					if not (name == "Flint" or context.touchedMarks[k]) then
						isPurpleMark = name == "Alder"
						preciseKind = standInPrecise and "Precise Convert"
							or isPurpleMark and preciseMarkActive and not scorchingStarAura and "Precise Purple"
							or (not preciseMarkActive or scorchingStarAura) and "Precise"

						if
							(not preciseKind or preciseKind == "Precise")
							and not isPurpleMark
							and not (not preciseMarkActive or scorchingStarAura)
						then
							if not opts.avoid then
								opts.avoid = {}
							end

							opts.avoid[k] = 7
						end

						if preciseKind then
							if
								not (
									(not opts.ignorefield or context.getFieldAt(k.Position))
										and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
									or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
								)
							then
								preciseDistance = context.distanceTo(k.Position, true)

								if not bestPrecise or preciseDistance < bestPrecise.d then
									bestPrecise = { name = preciseKind, d = preciseDistance, v = k }
								end
							end
						end
					end
				end
			else
				for k, preciseMark in pairs(tracked.precise2) do
					preciseCount += 1

					if not preciseMark.Touched and not context.touchedMarks[preciseMark] then
						precise2Kind = standInPrecise and "Precise2Convert"
							or preciseMark.Mark and preciseMarkActive and not scorchingStarAura and "Precise2Purple"
							or (not preciseMarkActive or scorchingStarAura) and "Precise2"

						if precise2Kind ~= "Precise2Convert" then
							ownGroup = tracked.precisegroup[k]

							for k2, groupValue in pairs(tracked.precisegroup) do
								if ownGroup ~= groupValue then
									if not (not preciseMarkActive or scorchingStarAura) then
										otherMark = tracked.precise2[k2]

										if
											not (
												not otherMark
												or not (
													not otherMark.Mark
													and not otherMark.Touched
													and not context.touchedMarks[otherMark]
												)
											)
										then
											if not opts.avoid then
												opts.avoid = {}
											end

											opts.avoid[otherMark] = 7
										end
									end
								else
									sameGroupMark = tracked.precise2[k2]

									if
										not (
											not sameGroupMark or not (not sameGroupMark.Mark and sameGroupMark.Touched)
										)
									then
										precise2Kind = "Precise2All"
									end
								end
							end
						end

						if
							(not precise2Kind or precise2Kind == "Precise2")
							and not preciseMark.Mark
							and not (not preciseMarkActive or scorchingStarAura)
						then
							if not opts.avoid then
								opts.avoid = {}
							end

							opts.avoid[preciseMark] = 7
						end

						if precise2Kind then
							if
								not (
									(not opts.ignorefield or context.getFieldAt(preciseMark.Position))
										and not (not opts.ignorefield and context.getFieldAt(preciseMark.Position) == context.currentField())
									or not (not opts.avoid or not context.isPathClear(preciseMark.Position, opts.avoid))
								)
							then
								precise2Distance = context.distanceTo(preciseMark.Position, true)

								if not bestPrecise or precise2Distance < bestPrecise.d then
									bestPrecise = { name = precise2Kind, d = precise2Distance, v = preciseMark }
								end
							end
						end
					end
				end
			end
		end

		if not opts.nowait and autofarm.farmshowers then
			for k, shower in pairs(tracked.showers) do
				showerWalkTime = context.distanceTo(k.Position, true) / context.getHumanoid().WalkSpeed
				start = k.Name == true and k.Start or shower
				showerArrival = os.time() + showerWalkTime

				if showerArrival < start + 1.9 then
					showerScore = start + showerWalkTime + (start + 1.9 - showerArrival)

					if
						(not bestTarget or showerScore < bestTarget.score)
						and not (
							(not opts.ignorefield or context.getFieldAt(k.Position))
								and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
							or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
						)
					then
						bestTarget = { v = k, score = showerScore }
					end
				end
			end

			if bestTarget then
				return "Shower", bestTarget.v
			end
		end

		if not (not bestPrecise or not (bestPrecise.name == "Precise" or not not (preciseCount > 2))) then
			return bestPrecise.name, bestPrecise.v
		end

		if not (not autofarm.farmdupedtokens and not opts.dupedtokensquest) then
			for k, smileyEntry in pairs(tracked.dupedsmiley) do
				if type(k) == "number" then
					k = smileyEntry
				end

				target3 = k.Position - Vector3.new(0, 10, 0)
				if
					not (context.cfg().autofarm.smileytime < os.clock() - (k.Name == true and k.Start or smileyEntry))
					or (not opts.ignorefield or context.getFieldAt(target3)) and not (not opts.ignorefield and context.getFieldAt(
						target3
					) == context.currentField())
					or not (not opts.avoid or not context.isPathClear(target3, opts.avoid))
				then
					continue
				end
				return "Duped Smiley", k
			end

			if not context.buffs().Bear then
				for k, bearEntry in pairs(tracked.dupedbear) do
					if type(k) == "number" then
						k = bearEntry
					end

					target2 = k.Position - Vector3.new(0, 10, 0)
					if
						os.clock() - (k.Name == true and k.Start or bearEntry) > 10
						and not (
							(not opts.ignorefield or context.getFieldAt(target2))
								and not (not opts.ignorefield and context.getFieldAt(target2) == context.currentField())
							or not (not opts.avoid or not context.isPathClear(target2, opts.avoid))
						)
					then
						return "Duped Bear", k
					end
				end
			end
		end

		if not (not autofarm.farmblooms and not autofarm.farmpetals and not opts.petals) then
			for k in pairs(tracked.petals) do
				if not context.touchedMarks[k] and (k.Name == true or not k:FindFirstChild("CollectSound")) then
					if
						(not opts.ignorefield or context.getFieldAt(k.Position))
						and (k.Name ~= true or k.ZoneName ~= context.currentFieldName())
					then
						if
							k.Name == true
							or not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
						then
							continue
						end
					end

					if not opts.avoid or not context.isPathClear(k.Position, opts.avoid) then
						petalDistance = context.distanceTo(k.Position, true)

						if not bestTarget or petalDistance < bestTarget.d then
							bestTarget = { d = petalDistance, v = k }
						end
					end
				end
			end

			if bestTarget then
				return "Petal", bestTarget.v
			end
		end

		if not (not autofarm.farmdupedtokens and not opts.dupedtokensquest) then
			for k, dupedtoken in pairs(tracked.dupedtokens) do
				if type(k) == "number" then
					k = dupedtoken
				end

				target = k.Position - Vector3.new(0, 10, 0)

				if os.clock() - (k.Name == true and k.Start or dupedtoken.time) > 2 then
					if not opts.dupedtokensquest then
						if
							not context.tokenPriority.duped[string.match(
								k.Name == true and k.Icon or dupedtoken.decal.Texture,
								"%d+"
							)]
						then
							continue
						end
					end

					if
						not (
							(not opts.ignorefield or context.getFieldAt(target))
								and not (not opts.ignorefield and context.getFieldAt(target) == context.currentField())
							or not (not opts.avoid or not context.isPathClear(target, opts.avoid))
						)
					then
						dupedDistance = context.distanceTo(target, true)

						if not bestTarget or dupedDistance < bestTarget.d then
							bestTarget = { d = dupedDistance, v = k }
						end
					end
				end
			end

			if bestTarget then
				return "Duped", bestTarget.v
			end
		end

		if
			not (
				not autofarm.farmpuppyball
				or not (
					not context.buffs().ReindeerFetch
					or context.buffs().ReindeerFetch.Text.Text ~= "x10"
					or context.buffs().ReindeerFetch.Percent.Size.Y.Scale < 0.5
				)
			)
		then
			for k in pairs(tracked.puppyball) do
				if
					not context.touchedMarks[k]
					and not (
						(not opts.ignorefield or context.getFieldAt(k.Position))
							and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
						or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
					)
				then
					return "Puppy Ball", k
				end
			end
		end

		if
			not opts.nowait and autofarm.farmcoconuts
			or not (
				not context.cfg().convert.coconut
				or not (
					context.cfg().convert.coconutAt
					<= context.localPlayer.CoreStats.Pollen.Value
						/ context.localPlayer.CoreStats.Capacity.Value
						* 100
				)
			)
		then
			for k, coconut in pairs(tracked.coconuts) do
				coconutWalkTime = context.distanceTo(k.Position, true) / context.getHumanoid().WalkSpeed
				start6 = k.Name == true and k.Start or coconut
				coconutArrival = os.time() + coconutWalkTime

				if coconutArrival < start6 + 2.4 then
					coconutScore = start6 + coconutWalkTime + (start6 + 2.4 - coconutArrival)

					if
						(not bestTarget or coconutScore < bestTarget.score)
						and not (
							(not opts.ignorefield or context.getFieldAt(k.Position))
								and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
							or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
						)
					then
						bestTarget = { v = k, score = coconutScore }
					end
				end
			end

			if bestTarget then
				return "Coconut", bestTarget.v
			end
		end

		local lob = not view and context.pickLob(opts)
		if lob then
			return "Lob", lob
		end

		if
			not opts.blooms
			or not (
				not opts.origin
				and not opts.range
				and (not autofarm.autoscorchingstar or not context.buffs()["Scorching Star Aura"])
			)
		then
			for k in pairs(tracked.tokenlink) do
				if not opts.checkheight or math.abs(k.Position.Y - context.getRootPart().Position.Y) < 6 then
					if not opts.ignorefield or context.getFieldAt(k.Position) then
						if opts.ignorefield then
							continue
						end

						if context.getFieldAt(k.Position) ~= context.currentField() then
							continue
						end
					end

					if not opts.avoid or not context.isPathClear(k.Position, opts.avoid) then
						linkDistance = context.distanceTo(k.Position, true)

						if not bestToken or linkDistance < bestToken.d then
							bestToken = { d = linkDistance, v = k }
						end
					end
				end
			end

			if bestToken then
				return "Token", bestToken.v
			end

			for k in pairs(tracked.tokens) do
				tokenIsCached = k.Name == true
				icon = tokenIsCached and k.Icon or k.FrontDecal.Texture

				if
					not (
						not opts.loot2
							and not (not autofarm.ignorehoneytokens and not opts.loot or not (icon == "rbxassetid://1472135114" or icon == "rbxassetid://2028574353"))
						or not (
							(not opts.checkheight or math.abs(k.Position.Y - context.getRootPart().Position.Y) < 6)
							and not (
								(not opts.ignorefield or context.getFieldAt(k.Position))
									and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
								or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
							)
						)
					)
				then
					tokenDistance = context.distanceTo(k.Position, true)

					if
						not opts.ignoreprio
						and (not bestToken or tokenDistance < bestToken.d)
						and not (
							(not tokenIsCached or not k.Rainbow)
							and not (
								not tokenIsCached and k:FindFirstChild("Spots")
								or not (
									(not opts.loot or not context.tokenPriority.sprout[string.match(icon, "%d+")])
									and not (
										not opts.loot and context.tokenPriority.autofarm[string.match(icon, "%d+")]
									)
								)
							)
						)
					then
						bestToken = { d = tokenDistance, v = k }
					elseif not opts.range or (opts.origin - k.Position).magnitude < opts.range then
						buffName = context.buffNames[icon]
						buffTimeLeft = nil

						if buffName then
							buffTile = context.secureCall()(context.gameApi().BuffTile, buffName)

							if buffTile then
								timerStart = buffTile.TimerStart
								timerDur = buffTile.TimerDur
								buffTimeLeft = (buffTile.TimerDur - (os.time() - timerStart)) / timerDur
							end
						end

						if
							(
								not fallbackToken
								or not (
									(
										not buffTimeLeft
										or not (not fallbackToken.timeleft or buffTimeLeft < fallbackToken.timeleft)
									) and not (not fallbackToken.timeleft and tokenDistance < fallbackToken.d)
								)
							)
							and not (
								not opts.loot
								and not opts.skipoverlap
								and not (
									not context.cfg().autofarm.farmballoons2
										and not context.cfg().autofarm.farmmarks
									or context.questTasks:check(k.Position)
								)
							)
						then
							fallbackToken = { d = tokenDistance, v = k, timeleft = buffTimeLeft }
						end
					end
				end
			end

			if bestToken then
				return "Token", bestToken.v
			end

			if not opts.loot then
				if autofarm.farmclouds then
					scale = context.buffs().Cloud and context.buffs().Cloud.Size.Y.Scale or 0

					if scale < 0.25 then
						for k in pairs(tracked.clouds) do
							if
								not (
									(not opts.ignorefield or context.getFieldAt(k.Plane.Position))
										and not (not opts.ignorefield and context.getFieldAt(k.Plane.Position) == context.currentField())
									or not (not opts.avoid or not context.isPathClear(k.Plane.Position, opts.avoid))
								)
							then
								cloudDistance = context.distanceTo(k.Plane.Position, true)

								if not bestTarget or cloudDistance < bestTarget.d then
									bestTarget = { d = cloudDistance, v = k.Plane }
								end
							end
						end

						if bestTarget then
							return "Cloud", bestTarget.v
						end
					end
				end

				if autofarm.farmfuzzbombs then
					for k in pairs(tracked.fuzzbombs) do
						if
							not (
								not k:FindFirstChild("Plane")
								or not (
									(not opts.range or (opts.origin - k.Plane.Position).magnitude < opts.range)
									and not (
										(not opts.ignorefield or context.getFieldAt(k.Plane.Position))
											and not (not opts.ignorefield and context.getFieldAt(k.Plane.Position) == context.currentField())
										or not (not opts.avoid or not context.isPathClear(k.Plane.Position, opts.avoid))
									)
								)
							)
						then
							fuzzDistance = context.distanceTo(k.Plane.Position, true)

							if not bestTarget or fuzzDistance < bestTarget.d then
								bestTarget = { d = fuzzDistance, v = k.Plane }
							end
						end
					end

					if bestTarget then
						return "Fuzz", bestTarget.v
					end
				end

				if
					not (
						not autofarm.farmbubbles
						and (
							not autofarm.autopopstar
							or not context.buffs()["Pop Star Aura"] and not context.buffs()["Tidal Surge"]
						)
					)
				then
					for k, bubble in pairs(tracked.bubbles) do
						if type(k) == "number" then
							k = bubble
						end

						if not opts.range or (opts.origin - k.Position).magnitude < opts.range then
							if not opts.ignorefield or context.getFieldAt(k.Position) then
								if opts.ignorefield then
									continue
								end

								if context.getFieldAt(k.Position) ~= context.currentField() then
									continue
								end
							end

							if not opts.avoid or not context.isPathClear(k.Position, opts.avoid) then
								bubbleDistance = context.distanceTo(k.Position, true)

								if
									canReachBubble(k, bubbleDistance)
									and (not bestTarget or bubbleDistance < bestTarget.d)
								then
									bestTarget = { d = bubbleDistance, v = k }
								end
							end
						end
					end

					if bestTarget then
						return "Bubble", bestTarget.v
					end
				end

				if autofarm.farmfires then
					scale2 = context.buffs().Flame and context.buffs().Flame.Size.Y.Scale or 0

					if scale2 < 0.85 then
						local flameKind, flameTarget = pickFlameCluster(opts, tracked)
						if flameKind then
							return flameKind, flameTarget
						end
					elseif not (not autofarm.autoscorchingstar or not context.buffs()["Scorching Star Aura"]) then
						if context.cfg().autofarm.scorchingscore == 0 then
							local flameKind, flameTarget = pickFlameCluster(opts, tracked)
							if flameKind then
								return flameKind, flameTarget
							end
						else
							scorchingStacks = tonumber(string.match(context.buffs()["Scorching Star Aura"].Text, "%d+"))
								or 0

							if scorchingStacks < context.cfg().autofarm.scorchingscore then
								local flameKind, flameTarget = pickFlameCluster(opts, tracked)
								if flameKind then
									return flameKind, flameTarget
								end
							end
						end
					end
				elseif not (not autofarm.autoscorchingstar or not context.buffs()["Scorching Star Aura"]) then
					if context.cfg().autofarm.scorchingscore == 0 then
						local flameKind, flameTarget = pickFlameCluster(opts, tracked)
						if flameKind then
							return flameKind, flameTarget
						end
					else
						scorchingStacks = tonumber(string.match(context.buffs()["Scorching Star Aura"].Text, "%d+"))
							or 0

						if scorchingStacks < context.cfg().autofarm.scorchingscore then
							local flameKind, flameTarget = pickFlameCluster(opts, tracked)
							if flameKind then
								return flameKind, flameTarget
							end
						end
					end
				end

				if autofarm.farmtriangulate then
					for k in pairs(tracked.triangulate) do
						if
							(not opts.range or (opts.origin - k.Position).magnitude < opts.range)
							and not (
								(not opts.ignorefield or context.getFieldAt(k.Position))
									and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
								or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
							)
						then
							return "Triangulate"
						end
					end
				end
			end

			if fallbackToken then
				return "Token", fallbackToken.v
			end

			if not opts.loot and autofarm.farmleaves then
				for k in pairs(tracked.leaves) do
					if
						(not opts.range or (opts.origin - k.Position).magnitude < opts.range)
						and not (
							(not opts.ignorefield or context.getFieldAt(k.Position))
								and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
							or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
						)
					then
						leafDistance = context.distanceTo(k.Position, true)

						if not bestTarget or leafDistance < bestTarget.d then
							bestTarget = { d = leafDistance, v = k }
						end
					end
				end

				if bestTarget then
					return "Leaf", bestTarget.v
				end
			end

			return
		end

		bestBloom = nil

		for k in pairs(tracked.blooms) do
			Stem = k:FindFirstChild("Stem")

			if
				not (
					not Stem
					or (not opts.ignorefield or context.getFieldAt(Stem.Position)) and not (not opts.ignorefield and context.getFieldAt(
						Stem.Position
					) == context.currentField())
					or not (not opts.avoid or not context.isPathClear(Stem.Position, opts.avoid))
				)
			then
				bloomDistance = context.distanceTo(Stem.Position, true)

				if not bestBloom or bloomDistance < bestBloom.d then
					bestBloom = { d = bloomDistance, v = Stem }
				end
			end
		end

		if not bestBloom then
			for k in pairs(tracked.tokenlink) do
				if not opts.checkheight or math.abs(k.Position.Y - context.getRootPart().Position.Y) < 6 then
					if not opts.ignorefield or context.getFieldAt(k.Position) then
						if opts.ignorefield then
							continue
						end

						if context.getFieldAt(k.Position) ~= context.currentField() then
							continue
						end
					end

					if not opts.avoid or not context.isPathClear(k.Position, opts.avoid) then
						linkDistance = context.distanceTo(k.Position, true)

						if not bestToken or linkDistance < bestToken.d then
							bestToken = { d = linkDistance, v = k }
						end
					end
				end
			end

			if bestToken then
				return "Token", bestToken.v
			end

			for k in pairs(tracked.tokens) do
				tokenIsCached = k.Name == true
				icon = tokenIsCached and k.Icon or k.FrontDecal.Texture

				if
					not (
						not opts.loot2
							and not (not autofarm.ignorehoneytokens and not opts.loot or not (icon == "rbxassetid://1472135114" or icon == "rbxassetid://2028574353"))
						or not (
							(not opts.checkheight or math.abs(k.Position.Y - context.getRootPart().Position.Y) < 6)
							and not (
								(not opts.ignorefield or context.getFieldAt(k.Position))
									and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
								or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
							)
						)
					)
				then
					tokenDistance = context.distanceTo(k.Position, true)

					if
						not opts.ignoreprio
						and (not bestToken or tokenDistance < bestToken.d)
						and not (
							(not tokenIsCached or not k.Rainbow)
							and not (
								not tokenIsCached and k:FindFirstChild("Spots")
								or not (
									(not opts.loot or not context.tokenPriority.sprout[string.match(icon, "%d+")])
									and not (
										not opts.loot and context.tokenPriority.autofarm[string.match(icon, "%d+")]
									)
								)
							)
						)
					then
						bestToken = { d = tokenDistance, v = k }
					elseif not opts.range or (opts.origin - k.Position).magnitude < opts.range then
						buffName = context.buffNames[icon]
						buffTimeLeft = nil

						if buffName then
							buffTile = context.secureCall()(context.gameApi().BuffTile, buffName)

							if buffTile then
								timerStart = buffTile.TimerStart
								timerDur = buffTile.TimerDur
								buffTimeLeft = (buffTile.TimerDur - (os.time() - timerStart)) / timerDur
							end
						end

						if
							(
								not fallbackToken
								or not (
									(
										not buffTimeLeft
										or not (not fallbackToken.timeleft or buffTimeLeft < fallbackToken.timeleft)
									) and not (not fallbackToken.timeleft and tokenDistance < fallbackToken.d)
								)
							)
							and not (
								not opts.loot
								and not opts.skipoverlap
								and not (
									not context.cfg().autofarm.farmballoons2
										and not context.cfg().autofarm.farmmarks
									or context.questTasks:check(k.Position)
								)
							)
						then
							fallbackToken = { d = tokenDistance, v = k, timeleft = buffTimeLeft }
						end
					end
				end
			end

			if bestToken then
				return "Token", bestToken.v
			end

			if not opts.loot then
				if autofarm.farmclouds then
					scale = context.buffs().Cloud and context.buffs().Cloud.Size.Y.Scale or 0

					if scale < 0.25 then
						for k in pairs(tracked.clouds) do
							if
								not (
									(not opts.ignorefield or context.getFieldAt(k.Plane.Position))
										and not (not opts.ignorefield and context.getFieldAt(k.Plane.Position) == context.currentField())
									or not (not opts.avoid or not context.isPathClear(k.Plane.Position, opts.avoid))
								)
							then
								cloudDistance = context.distanceTo(k.Plane.Position, true)

								if not bestTarget or cloudDistance < bestTarget.d then
									bestTarget = { d = cloudDistance, v = k.Plane }
								end
							end
						end

						if bestTarget then
							return "Cloud", bestTarget.v
						end
					end
				end

				if autofarm.farmfuzzbombs then
					for k in pairs(tracked.fuzzbombs) do
						if
							not (
								not k:FindFirstChild("Plane")
								or not (
									(not opts.range or (opts.origin - k.Plane.Position).magnitude < opts.range)
									and not (
										(not opts.ignorefield or context.getFieldAt(k.Plane.Position))
											and not (not opts.ignorefield and context.getFieldAt(k.Plane.Position) == context.currentField())
										or not (not opts.avoid or not context.isPathClear(k.Plane.Position, opts.avoid))
									)
								)
							)
						then
							fuzzDistance = context.distanceTo(k.Plane.Position, true)

							if not bestTarget or fuzzDistance < bestTarget.d then
								bestTarget = { d = fuzzDistance, v = k.Plane }
							end
						end
					end

					if bestTarget then
						return "Fuzz", bestTarget.v
					end
				end

				if
					not (
						not autofarm.farmbubbles
						and (
							not autofarm.autopopstar
							or not context.buffs()["Pop Star Aura"] and not context.buffs()["Tidal Surge"]
						)
					)
				then
					for k, bubble in pairs(tracked.bubbles) do
						if type(k) == "number" then
							k = bubble
						end

						if not opts.range or (opts.origin - k.Position).magnitude < opts.range then
							if not opts.ignorefield or context.getFieldAt(k.Position) then
								if opts.ignorefield then
									continue
								end

								if context.getFieldAt(k.Position) ~= context.currentField() then
									continue
								end
							end

							if not opts.avoid or not context.isPathClear(k.Position, opts.avoid) then
								bubbleDistance = context.distanceTo(k.Position, true)

								if
									canReachBubble(k, bubbleDistance)
									and (not bestTarget or bubbleDistance < bestTarget.d)
								then
									bestTarget = { d = bubbleDistance, v = k }
								end
							end
						end
					end

					if bestTarget then
						return "Bubble", bestTarget.v
					end
				end

				if autofarm.farmfires then
					scale2 = context.buffs().Flame and context.buffs().Flame.Size.Y.Scale or 0

					if scale2 < 0.85 then
						local flameKind, flameTarget = pickFlameCluster(opts, tracked)
						if flameKind then
							return flameKind, flameTarget
						end
					elseif not (not autofarm.autoscorchingstar or not context.buffs()["Scorching Star Aura"]) then
						if context.cfg().autofarm.scorchingscore == 0 then
							local flameKind, flameTarget = pickFlameCluster(opts, tracked)
							if flameKind then
								return flameKind, flameTarget
							end
						else
							scorchingStacks = tonumber(string.match(context.buffs()["Scorching Star Aura"].Text, "%d+"))
								or 0

							if scorchingStacks < context.cfg().autofarm.scorchingscore then
								local flameKind, flameTarget = pickFlameCluster(opts, tracked)
								if flameKind then
									return flameKind, flameTarget
								end
							end
						end
					end
				elseif not (not autofarm.autoscorchingstar or not context.buffs()["Scorching Star Aura"]) then
					if context.cfg().autofarm.scorchingscore == 0 then
						local flameKind, flameTarget = pickFlameCluster(opts, tracked)
						if flameKind then
							return flameKind, flameTarget
						end
					else
						scorchingStacks = tonumber(string.match(context.buffs()["Scorching Star Aura"].Text, "%d+"))
							or 0

						if scorchingStacks < context.cfg().autofarm.scorchingscore then
							local flameKind, flameTarget = pickFlameCluster(opts, tracked)
							if flameKind then
								return flameKind, flameTarget
							end
						end
					end
				end

				if autofarm.farmtriangulate then
					for k in pairs(tracked.triangulate) do
						if
							(not opts.range or (opts.origin - k.Position).magnitude < opts.range)
							and not (
								(not opts.ignorefield or context.getFieldAt(k.Position))
									and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
								or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
							)
						then
							return "Triangulate"
						end
					end
				end
			end

			if fallbackToken then
				return "Token", fallbackToken.v
			end

			if not opts.loot and autofarm.farmleaves then
				for k in pairs(tracked.leaves) do
					if
						(not opts.range or (opts.origin - k.Position).magnitude < opts.range)
						and not (
							(not opts.ignorefield or context.getFieldAt(k.Position))
								and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
							or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
						)
					then
						leafDistance = context.distanceTo(k.Position, true)

						if not bestTarget or leafDistance < bestTarget.d then
							bestTarget = { d = leafDistance, v = k }
						end
					end
				end

				if bestTarget then
					return "Leaf", bestTarget.v
				end
			end

			return
		end

		opts.origin = bestBloom.v.Position
		opts.range = 25

		for k in pairs(tracked.tokenlink) do
			if not opts.checkheight or math.abs(k.Position.Y - context.getRootPart().Position.Y) < 6 then
				if not opts.ignorefield or context.getFieldAt(k.Position) then
					if opts.ignorefield then
						continue
					end

					if context.getFieldAt(k.Position) ~= context.currentField() then
						continue
					end
				end

				if not opts.avoid or not context.isPathClear(k.Position, opts.avoid) then
					linkDistance = context.distanceTo(k.Position, true)

					if not bestToken or linkDistance < bestToken.d then
						bestToken = { d = linkDistance, v = k }
					end
				end
			end
		end

		if bestToken then
			return "Token", bestToken.v
		end

		for k in pairs(tracked.tokens) do
			tokenIsCached = k.Name == true
			icon = tokenIsCached and k.Icon or k.FrontDecal.Texture

			if
				not (
					not opts.loot2
						and not (not autofarm.ignorehoneytokens and not opts.loot or not (icon == "rbxassetid://1472135114" or icon == "rbxassetid://2028574353"))
					or not (
						(not opts.checkheight or math.abs(k.Position.Y - context.getRootPart().Position.Y) < 6)
						and not (
							(not opts.ignorefield or context.getFieldAt(k.Position))
								and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
							or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
						)
					)
				)
			then
				tokenDistance = context.distanceTo(k.Position, true)

				if
					not opts.ignoreprio
					and (not bestToken or tokenDistance < bestToken.d)
					and not (
						(not tokenIsCached or not k.Rainbow)
						and not (
							not tokenIsCached and k:FindFirstChild("Spots")
							or not (
								(not opts.loot or not context.tokenPriority.sprout[string.match(icon, "%d+")])
								and not (not opts.loot and context.tokenPriority.autofarm[string.match(icon, "%d+")])
							)
						)
					)
				then
					bestToken = { d = tokenDistance, v = k }
				elseif not opts.range or (opts.origin - k.Position).magnitude < opts.range then
					buffName = context.buffNames[icon]
					buffTimeLeft = nil

					if buffName then
						buffTile = context.secureCall()(context.gameApi().BuffTile, buffName)

						if buffTile then
							timerStart = buffTile.TimerStart
							timerDur = buffTile.TimerDur
							buffTimeLeft = (buffTile.TimerDur - (os.time() - timerStart)) / timerDur
						end
					end

					if
						(
							not fallbackToken
							or not (
								(
									not buffTimeLeft
									or not (not fallbackToken.timeleft or buffTimeLeft < fallbackToken.timeleft)
								) and not (not fallbackToken.timeleft and tokenDistance < fallbackToken.d)
							)
						)
						and not (
							not opts.loot
							and not opts.skipoverlap
							and not (
								not context.cfg().autofarm.farmballoons2 and not context.cfg().autofarm.farmmarks
								or context.questTasks:check(k.Position)
							)
						)
					then
						fallbackToken = { d = tokenDistance, v = k, timeleft = buffTimeLeft }
					end
				end
			end
		end

		if bestToken then
			return "Token", bestToken.v
		end

		if not opts.loot then
			if autofarm.farmclouds then
				if (context.buffs().Cloud and context.buffs().Cloud.Size.Y.Scale or 0) < 0.25 then
					for k in pairs(tracked.clouds) do
						if
							not (
								(not opts.ignorefield or context.getFieldAt(k.Plane.Position))
									and not (not opts.ignorefield and context.getFieldAt(k.Plane.Position) == context.currentField())
								or not (not opts.avoid or not context.isPathClear(k.Plane.Position, opts.avoid))
							)
						then
							cloudDistance = context.distanceTo(k.Plane.Position, true)

							if not bestTarget or cloudDistance < bestTarget.d then
								bestTarget = { d = cloudDistance, v = k.Plane }
							end
						end
					end

					if bestTarget then
						return "Cloud", bestTarget.v
					end
				end
			end

			if autofarm.farmfuzzbombs then
				for k in pairs(tracked.fuzzbombs) do
					if
						not (
							not k:FindFirstChild("Plane")
							or not (
								(not opts.range or (opts.origin - k.Plane.Position).magnitude < opts.range)
								and not (
									(not opts.ignorefield or context.getFieldAt(k.Plane.Position))
										and not (not opts.ignorefield and context.getFieldAt(k.Plane.Position) == context.currentField())
									or not (not opts.avoid or not context.isPathClear(k.Plane.Position, opts.avoid))
								)
							)
						)
					then
						fuzzDistance = context.distanceTo(k.Plane.Position, true)

						if not bestTarget or fuzzDistance < bestTarget.d then
							bestTarget = { d = fuzzDistance, v = k.Plane }
						end
					end
				end

				if bestTarget then
					return "Fuzz", bestTarget.v
				end
			end

			if
				not (
					not autofarm.farmbubbles
					and (
						not autofarm.autopopstar
						or not context.buffs()["Pop Star Aura"] and not context.buffs()["Tidal Surge"]
					)
				)
			then
				for k, bubble in pairs(tracked.bubbles) do
					if type(k) == "number" then
						k = bubble
					end

					if not opts.range or (opts.origin - k.Position).magnitude < opts.range then
						if not opts.ignorefield or context.getFieldAt(k.Position) then
							if opts.ignorefield then
								continue
							end

							if context.getFieldAt(k.Position) ~= context.currentField() then
								continue
							end
						end

						if not opts.avoid or not context.isPathClear(k.Position, opts.avoid) then
							bubbleDistance = context.distanceTo(k.Position, true)

							if
								canReachBubble(k, bubbleDistance) and (not bestTarget or bubbleDistance < bestTarget.d)
							then
								bestTarget = { d = bubbleDistance, v = k }
							end
						end
					end
				end

				if bestTarget then
					return "Bubble", bestTarget.v
				end
			end

			if not autofarm.farmfires then
				if not (not autofarm.autoscorchingstar or not context.buffs()["Scorching Star Aura"]) then
					if context.cfg().autofarm.scorchingscore == 0 then
						local flameKind, flameTarget = pickFlameCluster(opts, tracked)
						if flameKind then
							return flameKind, flameTarget
						end
					else
						scorchingStacks = tonumber(string.match(context.buffs()["Scorching Star Aura"].Text, "%d+"))
							or 0

						if scorchingStacks < context.cfg().autofarm.scorchingscore then
							local flameKind, flameTarget = pickFlameCluster(opts, tracked)
							if flameKind then
								return flameKind, flameTarget
							end
						end
					end
				end
			elseif (context.buffs().Flame and context.buffs().Flame.Size.Y.Scale or 0) < 0.85 then
				local flameKind, flameTarget = pickFlameCluster(opts, tracked)
				if flameKind then
					return flameKind, flameTarget
				end
			elseif not (not autofarm.autoscorchingstar or not context.buffs()["Scorching Star Aura"]) then
				if context.cfg().autofarm.scorchingscore == 0 then
					local flameKind, flameTarget = pickFlameCluster(opts, tracked)
					if flameKind then
						return flameKind, flameTarget
					end
				elseif
					(tonumber(string.match(context.buffs()["Scorching Star Aura"].Text, "%d+")) or 0)
					< context.cfg().autofarm.scorchingscore
				then
					local flameKind, flameTarget = pickFlameCluster(opts, tracked)
					if flameKind then
						return flameKind, flameTarget
					end
				end
			end

			if autofarm.farmtriangulate then
				for k in pairs(tracked.triangulate) do
					if
						(not opts.range or (opts.origin - k.Position).magnitude < opts.range)
						and not (
							(not opts.ignorefield or context.getFieldAt(k.Position))
								and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
							or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
						)
					then
						return "Triangulate"
					end
				end
			end
		end

		if fallbackToken then
			return "Token", fallbackToken.v
		end

		if not opts.loot and autofarm.farmleaves then
			for k in pairs(tracked.leaves) do
				if
					(not opts.range or (opts.origin - k.Position).magnitude < opts.range)
					and not (
						(not opts.ignorefield or context.getFieldAt(k.Position))
							and not (not opts.ignorefield and context.getFieldAt(k.Position) == context.currentField())
						or not (not opts.avoid or not context.isPathClear(k.Position, opts.avoid))
					)
				then
					leafDistance = context.distanceTo(k.Position, true)

					if not bestTarget or leafDistance < bestTarget.d then
						bestTarget = { d = leafDistance, v = k }
					end
				end
			end

			if bestTarget then
				return "Leaf", bestTarget.v
			end
		end
	end
	return pickTargetLegacy
end
