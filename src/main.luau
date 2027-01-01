local executorIdentity = getthreadidentity and getthreadidentity()

local function notifyRatlasError(message)
	warn("Ratlas:", message)
	pcall(function()
		local starterGui = cloneref and cloneref(game:GetService("StarterGui")) or game:GetService("StarterGui")
		starterGui:SetCore("SendNotification", { Title = "Ratlas", Text = message, Duration = 10 })
	end)
end

local function runRatlas(selectedConfigName, selectedConfig)
	if _G.loading then
		return
	end
	_G.loading = true
	local ok, result = pcall(function()
		if not getthreadidentity or getthreadidentity() < 8 then
			return (cloneref and cloneref(game:GetService("StarterGui")) or game:GetService("StarterGui")):SetCore(
				"SendNotification",
				{ Title = "Warning", Text = "Your executor is not supported.", Duration = 10 }
			)
		end

		while not game:IsLoaded() do
			task.wait()
		end

		local function getService(serviceName)
			return cloneref and cloneref(game:GetService(serviceName)) or game:GetService(serviceName)
		end

		local VirtualInputManager = getService("VirtualInputManager")
		local ReplicatedStorage = getService("ReplicatedStorage")
		local UserInputService = getService("UserInputService")
		local TeleportService = getService("TeleportService")
		local localPlayer = getService("Players").LocalPlayer
		local TweenService = getService("TweenService")
		local HttpService = getService("HttpService")
		local VirtualUser = getService("VirtualUser")
		local RunService = getService("RunService")
		local Lighting = getService("Lighting")

		while
			not localPlayer.PlayerGui:FindFirstChild("LoadingScreenGui")
			or localPlayer.PlayerGui.LoadingScreenGui.LoadingMessage.Visible
		do
			RunService.Heartbeat:Wait()
		end

		local function getUrl(fileName, v5)
			if fileName == "script.lua" then
			end

			if fileName == "script.lua" or fileName == "hivehub.lua" then
				return _G.githuburl and _G.githuburl .. "/" .. fileName
					or "https://raw.githubusercontent.com/Chris12089/atlasbss/main/" .. fileName
			end

			if not v5 then
				return _G.weburl and _G.weburl .. "/" .. fileName or "https://chris12089.github.io/atlas/" .. fileName
			end
			return _G.serverurl and _G.serverurl .. "/" .. fileName or "http://88.99.190.15/" .. fileName
		end

		if game.PlaceId == 15579077077 then
			return loadstring(game:HttpGet(getUrl("hivehub.lua")))()
		end

		if game.PlaceId ~= 1537690962 then
			local StarterGui = getService("StarterGui")
			return StarterGui:SetCore(
				"SendNotification",
				{ Title = "Warning", Text = "You're not in Bee Swarm Simulator.", Duration = 5 }
			)
		end

		if identifyexecutor then
			print(identifyexecutor())
		end

		local cfg = require("@s/core/config/defaults")()

		local farmPriorityNames = require("@s/farming/priorities/defaults")()

		local getFarmPriorities = require("@s/farming/priorities/order")(function()
			return cfg
		end, farmPriorityNames)

		local lobTypes = require("@s/farming/lobs/types")()
		local lobNames = {}
		local lobByIcon = {}

		for _, lob in ipairs(lobTypes) do
			table.insert(lobNames, lob.name)
			lobByIcon[lob.icon] = lob.name
		end

		local cache = {}

		local state = {
			hooks = {},
			bluefields = {},
			redfields = {},
			whitefields = {},
			conversions = 0,
			beesmas = workspace.Toys:FindFirstChild("Beesmas Tree") ~= nil,
			start = os.clock(),
		}
		local honeyStats = require("@s/statistics/honey")()

		local function getRootPart()
			return localPlayer.Character:WaitForChild("HumanoidRootPart")
		end

		local function getHumanoid()
			return localPlayer.Character:WaitForChild("Humanoid")
		end

		local threadCount = 0
		local secureCall = nil
		local remoteData = nil
		local questData = nil
		local questTasks = {}
		local input = {}
		local logger = {}
		local monsterSpawners = {}
		local gameApi = {}

		for _, child in ipairs(workspace.MonsterSpawners:GetChildren()) do
			monsterSpawners[child.Name] =
				{ MonsterType = child.MonsterType.Value, Position = child.Position, Name = child.Name }

			if not child:FindFirstChild("Attachment") then
				monsterSpawners[child.Name].timer = child.TimerAttachment.TimerGui.TimerLabel
			else
				monsterSpawners[child.Name].timer = child.Attachment.TimerGui.TimerLabel
			end
		end

		local gameGui = {
			RBChallenge = localPlayer.PlayerGui.ScreenGui.ChallengeInfo.RBChallengeInfo,
			ActivateButton = localPlayer.PlayerGui.ScreenGui.ActivateButton,
			MinigameLayer = localPlayer.PlayerGui.ScreenGui.MinigameLayer,
			Dialog = localPlayer.PlayerGui.ScreenGui.NPC,
		}

		local planterInfo = require("@s/features/planters/data")()

		local discord = require("@s/integrations/discord/state")()

		local toyUse = { time = {} }
		local inventory = { time = {} }

		local locations = require("@s/data/locations")()

		httprequest = function(requestOptions, v25)
			local ok, result = pcall(http_request, requestOptions)

			if not ok or not (not result.Success or not (result.StatusCode == 200 or result.StatusCode == 204)) then
				if ok then
					return result.Body
				end
				task.wait()
				logger.warn(result)
			elseif
				not result.Headers
				or not result.Headers["Content-Type"]
				or not string.find(result.Headers["Content-Type"], "text/html")
			then
				logger.warn(v25, result.StatusCode, "-", result.Body or result.StatusMessage)
			else
				logger.warn(v25, result.StatusCode)
			end
		end

		stopMovement = function()
			local humanoid = getHumanoid()

			if humanoid.health ~= 0 then
				local rootPart = getRootPart()
				humanoid:MoveTo(rootPart.Position)

				state.break1 = true

				if state.gyro then
					state.gyro:Destroy()
					state.gyro = nil
				end
			end
		end

		local threads = { list = {} }
		local connections = { list = {} }

		require("@s/core/game_api")(gameApi, function()
			return secureCall
		end, function(value)
			secureCall = value
		end, function()
			threadCount += 1
			return threadCount
		end, threads, ReplicatedStorage, gameGui, localPlayer)

		local mergeTable

		mergeTable = require("@s/utils/merge_table")

		local function saveConfig(cacheOnly)
			if not cacheOnly then
				writefile("atlas/" .. state.config .. ".json", HttpService:JSONEncode(cfg))
			else
				writefile("atlascache-" .. localPlayer.Name .. ".json", HttpService:JSONEncode(cache))
			end
		end

		local function waitForLanding()
			local now = os.clock()

			while true do
				if getHumanoid().Jump then
					if os.clock() - now < 4 then
						RunService.Heartbeat:Wait()
						continue
					end
					break
				end

				if getHumanoid():GetState() == Enum.HumanoidStateType.Freefall then
					if os.clock() - now < 4 then
						RunService.Heartbeat:Wait()
						continue
					end
					break
				elseif getHumanoid():GetState() == Enum.HumanoidStateType.Landed then
					if os.clock() - now < 4 then
						RunService.Heartbeat:Wait()
						continue
					end
					break
				elseif localPlayer.Character:FindFirstChild("Glider") then
					if os.clock() - now < 4 then
						RunService.Heartbeat:Wait()
						continue
					end
				end

				break
			end
		end

		local function disableJumpRequests()
			local disabledConnections = {}

			pcall(function()
				for _, connection in pairs(getconnections(UserInputService.JumpRequest)) do
					table.insert(disabledConnections, connection)
					connection:Disable()
				end
			end)

			getHumanoid().Jump = true

			for _, connection in ipairs(disabledConnections) do
				connection:Enable()
			end
		end

		local function distanceTo(target, flat)
			local position = getRootPart().Position
			local vector = flat

			if vector then
				local z = target.Z
				vector = Vector3.new(target.X, getRootPart().Position.Y, z)
			end

			return (position - (vector or target)).magnitude
		end

		local findMatch = require("@s/utils/find_match")

		local formatNumber = require("@s/utils/format_number")

		local formatTime = require("@s/utils/format_time")

		local deepCopy = require("@s/utils/deep_copy")

		local isPlanterItemConflict = require("@s/utils/planter_item_conflict")

		local serializeTable = require("@s/utils/serialize_table")

		require("@s/core/lifecycle")(threads, connections)

		local ui = {}
		local uiParts = {}

		if _G.atlas then
			_G.atlas:Destroy()
			local now = os.clock()

			while not (not _G.atlas or not (os.clock() - now < 3)) do
				RunService.Heartbeat:Wait()
			end
		end

		local ScreenGui = Instance.new("ScreenGui")
		local cleanupFinished = false
		local mobileToggleButton, controls, currentField, position, currentFieldName, vector, availableFields, setField, getFieldAt, isPathClear
		local randomFieldPosition, updateAvailableFields, tracked, watchBalloons, watchClouds, watchDupedTokens, watchStations, watchAlerts, watchFlames, watchFlowers
		local watchBlooms, watchNpcBees, watchRbcMobs, findMeteor

		do
			ScreenGui.ScreenInsets = Enum.ScreenInsets.None
			ScreenGui.Parent = gethui and gethui() or getService("CoreGui")
			_G.atlas = ScreenGui
			local visible = true
			local fieldClones = {}
			local vector2 = Vector2.new(450, 280)
			local vector22 = Vector2.new(450, 280)
			local vector23 = Vector2.new(450, 280)
			local vector24 = Vector2.new(450, 280)
			local color_ = Color3.fromRGB(21, 22, 23)
			local color_2 = Color3.fromRGB(30, 30, 30)
			local color_3 = Color3.fromRGB(42, 42, 42)
			local color_4 = Color3.fromRGB(52, 53, 56)
			local color_5 = Color3.fromRGB(65, 67, 71)
			local ImageLabel = Instance.new("Frame")
			ImageLabel.Name = "Window"
			ImageLabel.Active = true
			ImageLabel.BackgroundColor3 = color_
			ImageLabel.BorderSizePixel = 0
			ImageLabel.ClipsDescendants = true
			ImageLabel.Position = UDim2.new(0, 5, 0, 100)
			ImageLabel.Size = UDim2.new(0, vector22.X, 0, vector22.Y)
			ImageLabel.Parent = ScreenGui
			mobileToggleButton = ImageLabel

			local fieldImages = {
				["Dandelion Field"] = "rbxassetid://2908769047",
				["Sunflower Field"] = "rbxassetid://2908769405",
				["Mushroom Field"] = "rbxassetid://2908769124",
				["Clover Field"] = "rbxassetid://2908768973",
				["Blue Flower Field"] = "rbxassetid://2908768899",
				["Bamboo Field"] = "rbxassetid://2908768829",
				["Spider Field"] = "rbxassetid://2908769301",
				["Strawberry Field"] = "rbxassetid://2908769330",
				["Pineapple Patch"] = "rbxassetid://2908769153",
				["Stump Field"] = "rbxassetid://2908769372",
				["Cactus Field"] = "rbxassetid://2908768937",
				["Pumpkin Patch"] = "rbxassetid://2908769220",
				["Pine Tree Forest"] = "rbxassetid://2908769190",
				["Rose Field"] = "rbxassetid://2908818982",
				["Mountain Top Field"] = "rbxassetid://2908769086",
				["Coconut Field"] = "rbxassetid://2908769010",
				["Pepper Patch"] = "http://www.roblox.com/asset/?id=3835712489",
				None = "rbxassetid://10747384394",
			}

			local planterImages = {
				["Paper Planter"] = "rbxassetid://8310368347",
				["Ticket Planter"] = "rbxassetid://8346910600",
				["Sticker Planter"] = "rbxassetid://15742519363",
				["Festive Planter"] = "rbxassetid://8310370747",
				["Plastic Planter"] = "rbxassetid://8284642158",
				["Candy Planter"] = "rbxassetid://8284643507",
				["Red Clay Planter"] = "rbxassetid://8284644329",
				["Blue Clay Planter"] = "rbxassetid://8284645953",
				["Tacky Planter"] = "rbxassetid://8284648621",
				["Pesticide Planter"] = "rbxassetid://8284650236",
				["Petal Planter"] = "rbxassetid://8284657454",
				["Heat-Treated Planter"] = "rbxassetid://8284652694",
				["Hydroponic Planter"] = "rbxassetid://8284655951",
				["The Planter Of Plenty"] = "rbxassetid://8310373847",
				None = "rbxassetid://10747384394",
			}

			local activeTabFrame = nil
			local activeTabFrame2 = nil
			local activeTabButton = nil
			local dragState = nil

			connections:Add(
				"drag",
				UserInputService.InputChanged:Connect(function(n)
					if
						dragState
						and (
							n.UserInputType == Enum.UserInputType.MouseMovement
							or n.UserInputType == Enum.UserInputType.Touch
						)
					then
						for P, Z in pairs(dragState) do
							if Z == "resize" or Z == "resize2" then
								local l = n.Position.X - P.AbsolutePosition.X
								local o = n.Position.Y - P.AbsolutePosition.Y
								local p = Z == "resize" and vector2 or vector23

								if l >= p.X and o >= p.Y then
									P.Size = UDim2.new(0, l, 0, o)

									if Z == "resize" then
										vector22 = Vector2.new(l, o)
									else
										vector24 = Vector2.new(l, o)
									end
								elseif l >= p.X then
									P.Size = UDim2.new(0, l, 0, p.Y)

									if Z == "resize" then
										vector22 = Vector2.new(l, p.Y)
									else
										vector24 = Vector2.new(l, p.Y)
									end
								elseif o >= p.Y then
									P.Size = UDim2.new(0, p.X, 0, o)

									if Z == "resize" then
										vector22 = Vector2.new(p.X, o)
									else
										vector24 = Vector2.new(p.X, o)
									end
								else
									P.Size = UDim2.new(0, p.X, 0, p.Y)

									if Z == "resize" then
										vector22 = Vector2.new(p.X, p.Y)
									else
										vector24 = Vector2.new(p.X, p.Y)
									end
								end
							elseif Z == "slider" then
								P(n)
							else
								local O = Z[2]
								local l = n.Position - Z[1]
								P.Position = UDim2.new(O.X.Scale, O.X.Offset + l.X, O.Y.Scale, O.Y.Offset + l.Y)
							end
						end
					end
				end)
			)

			connections:Add(
				"stopdrag",
				UserInputService.InputEnded:Connect(function(n)
					if
						n.UserInputType == Enum.UserInputType.MouseButton1
						or n.UserInputType == Enum.UserInputType.Touch
					then
						dragState = nil
					end
				end)
			)

			local title = "Ratlas"
			local uicolor = Color3.fromRGB(125, 21, 21)
			local isDesktop = ScreenGui.AbsoluteSize.X >= 850 and ScreenGui.AbsoluteSize.Y >= 500

			isDesktop = _G.desktop or isDesktop
			require("@s/ui/prefabs")(uiParts, uicolor, color_3, color_4, color_5)

			do
				local TextService = getService("TextService")

				if ScreenGui:FindFirstChild("Console") then
					ScreenGui.Console:Destroy()
				end

				logger.visible = false
				local Frame8 = Instance.new("Frame")
				Frame8.Name = "Console"
				Frame8.Active = true
				Frame8.BackgroundColor3 = color_
				Frame8.BackgroundTransparency = 0.05
				Frame8.BorderSizePixel = 0
				Frame8.ClipsDescendants = true
				Frame8.Position = UDim2.new(0, isDesktop and 775 or 475, 0, 100)
				Frame8.Size = UDim2.new(0, vector24.X, 0, vector24.Y)
				Frame8.Visible = false
				Frame8.Parent = ScreenGui
				local ScrollingFrame = Instance.new("ScrollingFrame")
				ScrollingFrame.AutomaticCanvasSize = Enum.AutomaticSize.XY
				ScrollingFrame.BackgroundTransparency = 1
				ScrollingFrame.BorderSizePixel = 0
				ScrollingFrame.CanvasSize = UDim2.new()
				ScrollingFrame.ElasticBehavior = Enum.ElasticBehavior.Never
				ScrollingFrame.ScrollBarThickness = 6
				ScrollingFrame.ScrollingDirection = Enum.ScrollingDirection.XY
				ScrollingFrame.Position = UDim2.new(0, 5, 0, 30)
				ScrollingFrame.Size = UDim2.new(1, -10, 1, -35)
				ScrollingFrame.Parent = Frame8
				local UIListLayout3 = Instance.new("UIListLayout")
				UIListLayout3.SortOrder = Enum.SortOrder.LayoutOrder
				UIListLayout3.Padding = UDim.new(0, 4)
				UIListLayout3.Parent = ScrollingFrame
				local Frame9 = Instance.new("Frame")
				Frame9.Name = "Resize"
				Frame9.BackgroundTransparency = 1
				Frame9.BorderSizePixel = 0
				Frame9.Position = UDim2.new(1, -20, 1, -20)
				Frame9.Size = UDim2.new(0, 20, 0, 20)
				Frame9.Parent = Frame8
				local UICorner5 = Instance.new("UICorner")
				UICorner5.CornerRadius = UDim.new(0, 5)
				UICorner5.Parent = Frame8

				Frame9.InputBegan:Connect(function(n)
					if
						n.UserInputType == Enum.UserInputType.MouseButton1
						or n.UserInputType == Enum.UserInputType.Touch
					then
						if not dragState then
							dragState = {}
						end

						dragState[Frame8] = "resize2"
					end
				end)

				local clone = uiParts.bar:Clone()
				local indicator = clone.Indicator
				clone.Title.Text = "Ratlas Console"
				clone.Parent = Frame8

				clone.InputBegan:Connect(function(n)
					if
						n.UserInputType == Enum.UserInputType.MouseButton1
						or n.UserInputType == Enum.UserInputType.Touch
					then
						if not dragState then
							dragState = {}
						end

						dragState[Frame8] = { n.Position, Frame8.Position }
					end
				end)

				indicator.MouseButton1Click:Connect(function()
					visible = not visible
					clone.Frame.Visible = visible
					TweenService
						:Create(Frame8, TweenInfo.new(0.1, Enum.EasingStyle.Linear, Enum.EasingDirection.In), {
							Size = visible and UDim2.new(0, vector24.X, 0, vector24.Y)
								or UDim2.new(0, vector24.X, 0, 25),
						})
						:Play()
					TweenService:Create(
						indicator,
						TweenInfo.new(0.1, Enum.EasingStyle.Linear, Enum.EasingDirection.In),
						{ Rotation = visible and 90 or 180 }
					):Play()
				end)

				logger.toggle = function(visible2)
					logger.visible = visible2
					Frame8.Visible = visible2
				end

				logger.size = function()
					return Frame8.AbsoluteSize, Frame8.AbsolutePosition
				end

				local now = os.clock()
				local pendingLogs = {}
				local consoleLines = {}
				local consoleLabels = {}

				logger.print = function(level, textColor3, ...)
					local args = { ... }
					local message

					if level ~= "Table" then
						for i = 1, #args do
							args[i] = tostring(args[i])
						end

						message = table.concat(args, " ")
					else
						local formattedArgs = table.create(#args)

						for i = 1, #args do
							local argValue = args[i]

							if type(argValue) ~= "table" then
								argValue = { argValue }
							end

							formattedArgs[i] = serializeTable(argValue)
						end

						message = table.concat(formattedArgs, "\n")
					end

					local prefix = "[" .. os.date("%X") .. "] [" .. level .. "] "
					local atBottom = ScrollingFrame.CanvasPosition.Y
						>= ScrollingFrame.AbsoluteCanvasSize.Y - ScrollingFrame.AbsoluteWindowSize.Y - 5

					for match in string.gmatch(message, "([^\n]+)") do
						local text = prefix .. match
						local textSize = TextService:GetTextSize(text, 14, Enum.Font.Ubuntu, Vector2.new(math.huge, 0))
						prefix = ""
						local TextLabel3 = Instance.new("TextLabel")
						TextLabel3.BackgroundTransparency = 1
						TextLabel3.Font = Enum.Font.Ubuntu
						TextLabel3.Text = text
						TextLabel3.TextSize = 14
						TextLabel3.TextColor3 = textColor3
						TextLabel3.TextXAlignment = Enum.TextXAlignment.Left
						TextLabel3.Size = UDim2.new(0, textSize.X, 0, 15)
						TextLabel3.Parent = ScrollingFrame
						table.insert(consoleLabels, TextLabel3)

						if not state.disconnect and not (not cfg.webhook.dashboard or cfg.webhook.key == "") then
							local insert = table.insert
							local v77 = pendingLogs
							local logEntry = {}
							local timestamp = DateTime.now()

							do
								local values = table.pack(match, level, timestamp:ToIsoDate())
								table.move(values, 1, values.n, 1, logEntry)
							end

							insert(v77, logEntry)

							if not now or os.clock() - now >= 40 then
								local batch = table.clone(pendingLogs)
								table.clear(pendingLogs)
								now = os.clock()
								local payloadLogs = {}

								for _, batchEntry in ipairs(batch) do
									table.insert(payloadLogs, {
										timestamp = batchEntry[3],
										log_level = batchEntry[2] == "Warn" and "warning"
											or batchEntry[2] == "Error" and "error"
											or "info",
										content = batchEntry[1],
									})
								end

								threadCount += 1

								threads:Add(threadCount, function()
									httprequest({
										Headers = {
											["Content-Type"] = "application/json",
											["X-API-Key"] = cfg.webhook.key,
										},
										Method = "POST",
										Url = "https://api.gumtune.net/logs/batch_new",
										Body = HttpService:JSONEncode({
											roblox_account_id = tostring(localPlayer.UserId),
											logs = payloadLogs,
										}),
									}, "Failed to send logs to dashboard:")
								end)
							end
						end

						if #consoleLabels > 30 then
							local oldestLabel = table.remove(consoleLabels, 1)

							if
								not state.disconnect
								and not (not cfg.webhook.enabled or not cfg.webhook.console or cfg.webhook.url == "")
							then
								table.insert(consoleLines, oldestLabel.Text)

								if #consoleLines >= 20 then
									local linesCopy = table.clone(consoleLines)
									table.clear(consoleLines)
									threadCount += 1

									threads:Add(threadCount, function()
										discord.Send(
											"Ratlas Console",
											"```" .. table.concat(linesCopy, "\n") .. "```",
											true
										)
									end)
								end
							end

							oldestLabel:Destroy()
						end
					end

					if atBottom then
						ScrollingFrame.CanvasPosition = Vector2.new(0, ScrollingFrame.AbsoluteCanvasSize.Y)
					end
				end
			end

			logger.log = function(...)
				logger.print("Info", Color3.fromRGB(255, 255, 255), ...)
			end

			logger.debug = function(...)
				logger.print("Debug", Color3.fromRGB(255, 255, 255), ...)
			end

			logger.warn = function(...)
				logger.print("Warn", Color3.fromRGB(255, 230, 30), ...)
			end

			logger.error = function(...)
				logger.print("Error", Color3.fromRGB(255, 0, 0), ...)
			end

			logger.table = function(...)
				logger.print("Table", Color3.fromRGB(255, 255, 255), ...)
			end

			do
				local ImageButton2 = Instance.new("ImageButton")
				ImageButton2.Name = "Button"
				ImageButton2.BackgroundTransparency = 1
				ImageButton2.Image = "rbxasset://textures/ui/TopBar/iconBase.png"
				ImageButton2.Position = UDim2.new(0.5, -22, 0, 12)
				ImageButton2.Size = UDim2.new(0, 44, 0, 44)
				ImageButton2.Parent = ScreenGui
				ImageButton2.Visible = false
				local UICorner5 = Instance.new("UICorner")
				UICorner5.Name = "UICorner"
				UICorner5.CornerRadius = UDim.new(0, 6)
				UICorner5.Parent = ImageButton2
				local ImageLabel4 = Instance.new("ImageLabel")
				ImageLabel4.Name = "Image"
				ImageLabel4.BackgroundTransparency = 1
				ImageLabel4.Image = "rbxassetid://120901539385431"
				ImageLabel4.Position = UDim2.new(0, 8, 0, 8)
				ImageLabel4.Size = UDim2.new(0, 28, 0, 28)
				ImageLabel4.Parent = ImageButton2

				ImageButton2.InputBegan:Connect(function(n)
					if
						n.UserInputType == Enum.UserInputType.MouseButton1
						or n.UserInputType == Enum.UserInputType.Touch
					then
						if not dragState then
							dragState = {}
						end

						dragState[ImageButton2] = { n.Position, ImageButton2.Position }
					end
				end)

				ImageButton2.MouseButton1Click:Connect(function()
					state.mobiletoggle = mobileToggleButton.Visible
					mobileToggleButton.Visible = not mobileToggleButton.Visible

					if cfg.misc.console then
						logger.toggle(mobileToggleButton.Visible)
					end
				end)
			end

			local UICorner5 = Instance.new("UICorner")
			UICorner5.CornerRadius = UDim.new(0, 5)
			UICorner5.Parent = ImageLabel

			do
				local clone = uiParts.bar:Clone()
				local indicator = clone.Indicator
				clone.Title.Text = title
				clone.Parent = ImageLabel

				clone.InputBegan:Connect(function(n)
					if
						n.UserInputType == Enum.UserInputType.MouseButton1
						or n.UserInputType == Enum.UserInputType.Touch
					then
						if not dragState then
							dragState = {}
						end

						dragState[ImageLabel] = { n.Position, ImageLabel.Position }
					end
				end)

				indicator.MouseButton1Click:Connect(function()
					visible = not visible
					clone.Frame.Visible = visible
					TweenService
						:Create(ImageLabel, TweenInfo.new(0.1, Enum.EasingStyle.Linear, Enum.EasingDirection.In), {
							Size = visible and UDim2.new(0, vector22.X, 0, vector22.Y)
								or UDim2.new(0, vector22.X, 0, 25),
						})
						:Play()
					TweenService:Create(
						indicator,
						TweenInfo.new(0.1, Enum.EasingStyle.Linear, Enum.EasingDirection.In),
						{ Rotation = visible and 90 or 180 }
					):Play()
				end)
			end

			local Frame8 = Instance.new("Frame")
			Frame8.Name = "TabButtons"
			Frame8.BackgroundColor3 = color_2
			Frame8.BackgroundTransparency = 1
			Frame8.BorderSizePixel = 0
			Frame8.Position = UDim2.new(0, 0, 0, 25)
			Frame8.Size = UDim2.new(0, 90, 1, -25)
			Frame8.Parent = ImageLabel
			local ScrollingFrame = Instance.new("ScrollingFrame")
			ScrollingFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
			ScrollingFrame.BackgroundTransparency = 1
			ScrollingFrame.BorderSizePixel = 0
			ScrollingFrame.CanvasSize = UDim2.new()
			ScrollingFrame.ScrollBarThickness = 0
			ScrollingFrame.ScrollingDirection = Enum.ScrollingDirection.Y
			ScrollingFrame.Position = UDim2.new(0, 5, 0, 5)
			ScrollingFrame.Size = UDim2.new(1, 0, 1, 0)
			ScrollingFrame.Parent = Frame8
			local UIPadding2 = Instance.new("UIPadding")
			UIPadding2.PaddingRight = UDim.new(0, 10)
			UIPadding2.PaddingBottom = UDim.new(0, 10)
			UIPadding2.Parent = ScrollingFrame
			local UIListLayout3 = Instance.new("UIListLayout")
			UIListLayout3.SortOrder = Enum.SortOrder.LayoutOrder
			UIListLayout3.Padding = UDim.new(0, 4)
			UIListLayout3.Parent = ScrollingFrame

			if isDesktop then
				Frame8.BackgroundTransparency = 0
				ImageLabel.Size = UDim2.new(0, 750, 0, 400)
				vector2 = Vector2.new(750, 400)
				vector22 = Vector2.new(750, 400)
				local UICorner6 = Instance.new("UICorner")
				UICorner6.CornerRadius = UDim.new(0, 5)
				UICorner6.Parent = Frame8
			end

			local Frame9 = Instance.new("Frame")
			Frame9.Name = "Resize"
			Frame9.BackgroundTransparency = 1
			Frame9.BorderSizePixel = 0
			Frame9.Position = UDim2.new(1, -20, 1, -20)
			Frame9.Size = UDim2.new(0, 20, 0, 20)
			Frame9.Parent = ImageLabel
			Frame9.ZIndex = 2

			Frame9.InputBegan:Connect(function(n)
				if
					n.UserInputType == Enum.UserInputType.MouseButton1
					or n.UserInputType == Enum.UserInputType.Touch
				then
					if not dragState then
						dragState = {}
					end

					dragState[ImageLabel] = "resize"
				end
			end)

			local Frame10 = Instance.new("Frame")
			Frame10.Name = "SearchBox"
			Frame10.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			Frame10.BackgroundTransparency = 0.96
			Frame10.BorderSizePixel = 0
			Frame10.Size = UDim2.new(1, 0, 0, 23)
			Frame10.Parent = ScrollingFrame
			local Frame11 = Instance.new("Frame")
			Frame11.Name = "Divider"
			Frame11.BackgroundColor3 = Color3.fromRGB(56, 56, 56)
			Frame11.BorderSizePixel = 0
			Frame11.Position = UDim2.new(0, 0, 0, 28)
			Frame11.Size = UDim2.new(1, 0, 0, 2)
			Frame11.Parent = ScrollingFrame
			local UICorner6 = Instance.new("UICorner")
			UICorner6.CornerRadius = UDim.new(0, 4)
			UICorner6.Parent = Frame10
			local TextBox = Instance.new("TextBox")
			TextBox.BackgroundTransparency = 1
			TextBox.Font = Enum.Font.GothamBold
			TextBox.PlaceholderText = "Search"
			TextBox.PlaceholderColor3 = Color3.fromRGB(237, 237, 237)
			TextBox.Text = ""
			TextBox.TextColor3 = Color3.fromRGB(237, 237, 237)
			TextBox.TextSize = 11.5
			TextBox.Position = UDim2.new(0, 0, 0, 0)
			TextBox.Size = UDim2.new(1, 0, 0, 23)
			TextBox.Parent = Frame10
			local ImageLabel4 = Instance.new("ImageLabel")
			ImageLabel4.Name = "SearchIcon"
			ImageLabel4.BackgroundTransparency = 1
			ImageLabel4.Image = "rbxassetid://10734943674"
			ImageLabel4.Position = UDim2.new(0, 5, 0, 5)
			ImageLabel4.Size = UDim2.new(0, 12, 0, 12)
			ImageLabel4.Parent = Frame10

			TextBox.Changed:Connect(function()
				if #TextBox.Text > 0 and TextBox.Text ~= "Search" then
					for _, child in ipairs(ScrollingFrame:GetChildren()) do
						if child.Name == "TextButton" then
							child.Visible = string.find(string.lower(child.Text), string.lower(TextBox.Text), 1, true)
								~= nil
						end
					end

					for _, fieldClone in pairs(fieldClones) do
						if string.find(string.lower(fieldClone[1]), string.lower(TextBox.Text), 1, true) then
							fieldClone[2].Visible = true
						end
					end
				else
					for _, child in ipairs(ScrollingFrame:GetChildren()) do
						if child.Name == "TextButton" then
							child.Visible = true
						end
					end
				end
			end)

			ui.AddTab = require("@s/ui/tabs")({
				uiParts = uiParts,
				ScrollingFrame = ScrollingFrame,
				isDesktop = isDesktop,
				TweenService = TweenService,
				ImageLabel = ImageLabel,
				fieldClones = fieldClones,
				threads = threads,
				localPlayer = localPlayer,
				saveConfig = saveConfig,
				connections = connections,
				getService = getService,
				fieldImages = fieldImages,
				planterImages = planterImages,
				uicolor = uicolor,
				ReplicatedStorage = ReplicatedStorage,
				ScreenGui = ScreenGui,
				color_4 = color_4,
				cfg = function()
					return cfg
				end,
				ui = function()
					return ui
				end,
				state = function()
					return state
				end,
				getActiveTabButton = function()
					return activeTabButton
				end,
				setActiveTabButton = function(value)
					activeTabButton = value
				end,
				getActiveTabFrame = function()
					return activeTabFrame
				end,
				setActiveTabFrame = function(value)
					activeTabFrame = value
				end,
				getActiveTabFrame2 = function()
					return activeTabFrame2
				end,
				setActiveTabFrame2 = function(value)
					activeTabFrame2 = value
				end,
				getDragState = function()
					return dragState
				end,
				setDragState = function(value)
					dragState = value
				end,
				nextThreadId = function()
					threadCount += 1
					return threadCount
				end,
			})

			ui.FarmPrioritiesModal = require("@s/ui/modals/farming_priorities")({
				ScreenGui = ScreenGui,
				uiParts = uiParts,
				cfg = function()
					return cfg
				end,
				getFarmPriorities = getFarmPriorities,
				saveConfig = saveConfig,
				UserInputService = UserInputService,
				getDragState = function()
					return dragState
				end,
				setDragState = function(value)
					dragState = value
				end,
			})

			ui.LobPrioritiesModal = require("@s/ui/modals/lob_priorities")({
				ScreenGui = ScreenGui,
				uiParts = uiParts,
				cfg = function()
					return cfg
				end,
				lobNames = lobNames,
				saveConfig = saveConfig,
				UserInputService = UserInputService,
				getDragState = function()
					return dragState
				end,
				setDragState = function(value)
					dragState = value
				end,
			})

			ui.Modal = require("@s/ui/modals/settings")({
				ScreenGui = ScreenGui,
				uiParts = uiParts,
				cfg = function()
					return cfg
				end,
				ui = function()
					return ui
				end,
				saveConfig = saveConfig,
				TweenService = TweenService,
				uicolor = uicolor,
				getDragState = function()
					return dragState
				end,
				setDragState = function(value)
					dragState = value
				end,
			})

			ui.AmuletModal = require("@s/ui/modals/amulet")({
				ScreenGui = ScreenGui,
				uiParts = uiParts,
				cfg = function()
					return cfg
				end,
				state = function()
					return state
				end,
				HttpService = HttpService,
				getUrl = getUrl,
				saveConfig = saveConfig,
				TweenService = TweenService,
				uicolor = uicolor,
				getDragState = function()
					return dragState
				end,
				setDragState = function(value)
					dragState = value
				end,
			})

			ui.Notify = require("@s/ui/notify")({
				ScreenGui = ScreenGui,
				logger = function()
					return logger
				end,
				threads = threads,
			})

			controls = {
				home = ui.AddTab("Home", "rbxassetid://10723415903", nil, true),
				farming = ui.AddTab("Farming", "rbxassetid://10723407389", true),
				combat = ui.AddTab("Combat", "rbxassetid://10734975692", true),
				quests = ui.AddTab("Quests", "rbxassetid://10709781824", true),
				planters = ui.AddTab("Planters", "rbxassetid://10747362748", true),
				toys = ui.AddTab("Toys", "rbxassetid://10747361919", true),
				rbc = ui.AddTab("RBC", "http://www.roblox.com/asset/?id=113324128574355", true),
				webhook = ui.AddTab("Webhook", "rbxassetid://10723426722", true),
				config = ui.AddTab("Config", "rbxassetid://10734950309", true),
				debug = ui.AddTab("Debug", "rbxassetid://10709782845", true),
			}

			currentField = nil
			position = nil
			currentFieldName = nil
			vector = nil
			availableFields = {}

			setField, getFieldAt, isPathClear, randomFieldPosition, updateAvailableFields =
				require("@s/farming/fields")({
					availableFields = function()
						return availableFields
					end,
					cfg = function()
						return cfg
					end,
					currentField = function()
						return currentField
					end,
					currentFieldName = function()
						return currentFieldName
					end,
					position = function()
						return position
					end,
					state = function()
						return state
					end,
					vector = function()
						return vector
					end,
					setCurrentField = function(value)
						currentField = value
					end,
					setCurrentFieldName = function(value)
						currentFieldName = value
					end,
					setPosition = function(value)
						position = value
					end,
					setVector = function(value)
						vector = value
					end,
					getHumanoid = getHumanoid,
					getRootPart = getRootPart,
				})

			tracked = {
				antfire = {},
				aphids = {},
				avoid = {},
				balloons = {},
				blooms = {},
				bubbles = {},
				clouds = {},
				cococrab = {},
				coconuts = {},
				combococonuts = {},
				commando = {},
				crabcoconuts = {},
				dupedbear = {},
				dupedsmiley = {},
				dupedtokens = {},
				fireflies = {},
				flames = {},
				fuzzbombs = {},
				guiding = {},
				grenades = {},
				kingbeetle = {},
				leaves = {},
				lobs = {},
				marks = {},
				meteors = {},
				mobs = {},
				petals = {},
				planters = {},
				precise = {},
				precise2 = {},
				precisegroup = {},
				precisemark = {},
				puffshrooms = {},
				puppyball = {},
				showers = {},
				slots = {},
				snowbear = {},
				sprinklers = {},
				sprouts = {},
				stickers = {},
				stumpsnail = {},
				triangulate = {},
				tunnelbear = {},
				totems = {},
				tokenlink = {},
				tokens = {},
				stickbug = {},
				giftedvicious = {},
				vicious = {},
				windy = {},
				windymob = {},
				cogs = {},
				mech = {},
				cogturrets = {},
				cogsaws = {},
				goldcogs = {},
				megamech = {},
				partycog = {},
				partymech = {},
				partycogturret = {},
				partymegamech = {},
			}

			if workspace:FindFirstChild("Collectibles") then
				connections:Add(
					"collectibles",
					workspace.Collectibles.ChildAdded:Connect(function(n)
						local u = n.FrontDecal.Texture

						if u == "rbxassetid://1629547638" then
							tracked.tokenlink[n] = true
						else
							tracked.tokens[n] = true
						end
					end)
				)

				connections:Add(
					"collectibles2",
					workspace.Collectibles.ChildRemoved:Connect(function(n)
						tracked.tokenlink[n] = nil
						tracked.tokens[n] = nil
					end)
				)
			end

			local slotIcons = {
				["rbxassetid://3690982763"] = "sprinkler",
				["rbxassetid://3012679515"] = "coconut",
				["rbxassetid://2863122826"] = "microconverter",
				["rbxassetid://2863468407"] = "fielddice",
				["rbxassetid://1838129169"] = "gumdrops",
				["rbxassetid://2314214749"] = "stinger",
			}

			for _, child in ipairs(localPlayer.PlayerGui.ScreenGui.PlayerActivesGui:GetChildren()) do
				threadCount += 1

				connections:Add(
					threadCount,
					child.ChildAdded:Connect(function(n)
						if n.Name == "ProtoTile" then
							local H = slotIcons[n.Stage.IconLabel.Image]

							if H then
								tracked.slots[H] = child
							end
						end
					end)
				)

				threadCount += 1

				connections:Add(
					threadCount,
					child.ChildRemoved:Connect(function(n)
						if n.Name == "ProtoTile" then
							local l = slotIcons[n.Stage.IconLabel.Image]

							if l then
								tracked.slots[l] = nil
							end
						end
					end)
				)

				local ProtoTile = child:FindFirstChild("ProtoTile")

				if ProtoTile then
					local slotName = slotIcons[ProtoTile.Stage.IconLabel.Image]

					if slotName then
						tracked.slots[slotName] = child
					end
				end
			end

			connections:Add(
				"planters",
				workspace.Planters.ChildAdded:Connect(function(child)
					if child.Name == "PlanterBulb" then
						if child:FindFirstChild("Gui Attach") then
							local textLabel = child["Gui Attach"]["Planter Gui"].Bar.TextLabel

							table.insert(tracked.planters, {
								field = getFieldAt(child.Position).Name,
								position = child.Position,
								name = string.match(textLabel.Text, "(.+)%s%("),
								puffshrooms = child.PuffshroomSpores,
								percent = child.GrowthPercent,
								textLabel = textLabel,
							})
						end
					end
				end)
			)

			connections:Add(
				"planters2",
				workspace.Planters.ChildRemoved:Connect(function(child)
					if child.Name == "PlanterBulb" then
						if child:FindFirstChild("Gui Attach") then
							local planterName =
								string.match(child["Gui Attach"]["Planter Gui"].Bar.TextLabel.Text, "(.+)%s%(")

							for i, planter in ipairs(tracked.planters) do
								if planter.name == planterName then
									table.remove(tracked.planters, i)
									break
								end
							end
						end
					end
				end)
			)

			for _, child in ipairs(workspace.Planters:GetChildren()) do
				if not (child.Name ~= "PlanterBulb" or not child:FindFirstChild("Gui Attach")) then
					local textLabel = child["Gui Attach"]["Planter Gui"].Bar.TextLabel
					local field = getFieldAt(child.Position)

					if field then
						table.insert(tracked.planters, {
							field = field.Name,
							position = child.Position,
							name = string.match(textLabel.Text, "(.+)%s%("),
							puffshrooms = child.PuffshroomSpores,
							percent = child.GrowthPercent,
							textLabel = textLabel,
						})
					end
				end
			end

			do
				local bossMobKeys = {
					["Coconut Crab (Lvl 12)"] = "cococrab",
					["King Beetle (Lvl 7)"] = "kingbeetle",
					["Stump Snail (Lvl 6)"] = "stumpsnail",
					["Tunnel Bear (Lvl 9)"] = "tunnelbear",
				}

				local mobTrackers = {
					Aphid = tracked.aphids,
					Stick = tracked.stickbug,
					Snowbear = tracked.snowbear,
					["Windy Bee"] = tracked.windymob,
					["Commando Chick"] = tracked.commando,
					["Gifted Vicious"] = tracked.giftedvicious,
					Vicious = tracked.vicious,
				}

				connections:Add(
					"monsters",
					workspace.Monsters.ChildAdded:Connect(function(child)
						local name = child.Name
						local bossKey = bossMobKeys[name]

						if not bossKey then
							if name ~= "Mondo Chick (Lvl 8)" then
								for k, mobTable in pairs(mobTrackers) do
									if not string.find(name, k, 1, true) then
										continue
									end
									mobTable[child] = true
									return
								end

								tracked.mobs[child] = true
							else
								tracked.mondo = child
							end
						else
							tracked[bossKey][child] = true
						end
					end)
				)

				connections:Add(
					"monsters2",
					workspace.Monsters.ChildRemoved:Connect(function(child)
						local name = child.Name
						local bossKey = bossMobKeys[name]

						if not bossKey then
							if name ~= "Mondo Chick (Lvl 8)" then
								for k, mobTable in pairs(mobTrackers) do
									if not string.find(name, k, 1, true) then
										continue
									end
									mobTable[child] = nil
									return
								end

								tracked.mobs[child] = nil
							else
								tracked.mondo = nil
							end
						else
							tracked[bossKey][child] = nil
						end
					end)
				)

				for _, child in ipairs(workspace.Monsters:GetChildren()) do
					local name = child.Name
					local bossKey = bossMobKeys[name]

					if not bossKey then
						if name ~= "Mondo Chick (Lvl 8)" then
							local matched = nil

							for k, mobTable in pairs(mobTrackers) do
								UIPadding2 = k

								if string.find(name, UIPadding2, 1, true) then
									mobTable[child] = true
									matched = true
									break
								end
							end

							if not matched then
								tracked.mobs[child] = true
							end
						else
							tracked.mondo = child
						end
					else
						tracked[bossKey][child] = true
					end
				end
			end

			connections:Add(
				"disconnect",
				getService("GuiService").ErrorMessageChanged:Connect(function(kickMessage)
					if not state.disconnect then
						if not (not cfg.webhook.enabled or cfg.webhook.url == "") then
							threadCount += 1

							threads:Add(threadCount, function()
								if not (not cfg.webhook.enabled or cfg.webhook.url == "") then
									httprequest({
										Method = "POST",
										Url = cfg.webhook.url,
										Headers = { ["Content-Type"] = "application/json" },
										Body = HttpService:JSONEncode({
											username = "Ratlas",
											avatar_url = getUrl("icon.png"),
											content = cfg.webhook.disconnectid ~= ""
													and "<@!" .. cfg.webhook.disconnectid .. "> " .. kickMessage
												or kickMessage,
										}),
									}, "Failed to send webhook:")
								end

								if not (not cfg.webhook.dashboard or cfg.webhook.key == "") then
									local logEntries = {}
									table.insert(
										logEntries,
										{ log_level = "error", content = "Kick message: " .. kickMessage }
									)

									httprequest({
										Headers = {
											["Content-Type"] = "application/json",
											["X-API-Key"] = cfg.webhook.key,
										},
										Method = "POST",
										Url = "https://api.gumtune.net/logs/batch_new",
										Body = HttpService:JSONEncode({
											roblox_account_id = tostring(localPlayer.UserId),
											logs = logEntries,
										}),
									}, "Failed to send logs to dashboard:")
								end
							end)
						elseif cfg.webhook.dashboard then
							if cfg.webhook.key ~= "" then
								threadCount += 1

								threads:Add(threadCount, function()
									if not (not cfg.webhook.enabled or cfg.webhook.url == "") then
										httprequest({
											Method = "POST",
											Url = cfg.webhook.url,
											Headers = { ["Content-Type"] = "application/json" },
											Body = HttpService:JSONEncode({
												username = "Ratlas",
												avatar_url = getUrl("icon.png"),
												content = cfg.webhook.disconnectid ~= ""
														and "<@!" .. cfg.webhook.disconnectid .. "> " .. kickMessage
													or kickMessage,
											}),
										}, "Failed to send webhook:")
									end

									if not (not cfg.webhook.dashboard or cfg.webhook.key == "") then
										local logEntries = {}
										table.insert(
											logEntries,
											{ log_level = "error", content = "Kick message: " .. kickMessage }
										)

										httprequest({
											Headers = {
												["Content-Type"] = "application/json",
												["X-API-Key"] = cfg.webhook.key,
											},
											Method = "POST",
											Url = "https://api.gumtune.net/logs/batch_new",
											Body = HttpService:JSONEncode({
												roblox_account_id = tostring(localPlayer.UserId),
												logs = logEntries,
											}),
										}, "Failed to send logs to dashboard:")
									end
								end)
							end
						end
					end

					local stats = discord.stats
					stats.Disconnects = stats.Disconnects + 1
					state.disconnect = true

					if cfg.misc.autorejoin2 then
						task.wait(3)
						TeleportService:TeleportCancel()
						TeleportService:Teleport(game.PlaceId, localPlayer)
					end
				end)
			)

			connections:Add(
				"reconnect",
				TeleportService.TeleportInitFailed:Connect(function()
					task.wait(3)
					TeleportService:TeleportCancel()
					TeleportService:Teleport(game.PlaceId, localPlayer)
				end)
			)

			connections:Add(
				"particles",
				workspace.Particles.ChildAdded:Connect(function(n)
					local L = n.Name

					if L == "WarningDisk" then
						if
							cfg.autofarm.farmmeteorshowers
							and RunService.Heartbeat:Wait()
							and n.BrickColor.Name == "Royal purple"
						then
							tracked.meteors[n] = true
						end

						if n.Size.X < 10 and cfg.autofarm.farmshowers then
							tracked.showers[n] = os.time()
						elseif n.Size.X > 38 then
							tracked.crabcoconuts[n] = os.time()

							if state.coconuts then
								state.coconuts += 1
							end
						elseif
							n.Size.X > 20
							and n.Size.X < 40
							and (cfg.autofarm.farmcoconuts or cfg.autofarm.farmcombococonuts or cfg.convert.coconut)
						then
							if n:FindFirstChild("GuiAttach") then
								tracked.combococonuts[n] = true
							else
								tracked.coconuts[n] = os.time()
								local P

								P = n.ChildAdded:Connect(function(l)
									if l.Name == "GuiAttach" then
										tracked.coconuts[n] = nil
										tracked.combococonuts[n] = true
										P:Disconnect()
									end
								end)

								task.wait(0.25)

								if P then
									P:Disconnect()
								end
							end
						elseif n.Size.X == 10 and cfg.combat.killvicious then
							tracked.avoid[n] = 8
						end
					elseif L == "AreaRing" and cfg.autofarm.farmmarks then
						tracked.marks[n] = true
					elseif
						L == "Bubble"
						and not state.bubbleHook
						and (
							cfg.autofarm.farmbubbles
							or cfg.autofarm.autopopstar
							or cfg.face.bubbles
							or cfg.face.gbubbles
						)
					then
						tracked.bubbles[n] = true
					elseif
						L == "Crosshair"
						and not state.precise
						and (cfg.autofarm.farmprecise or cfg.autofarm.farmprecisemark or cfg.convert.standInPrecise)
					then
						tracked.precise[n] = true
					elseif L == "DustBunnyInstance" and cfg.autofarm.farmfuzzbombs then
						tracked.fuzzbombs[n] = true
					elseif L == "Guiding Star" and cfg.autofarm.autoguidingstar then
						tracked.guiding[n] = true
					elseif L == "Grenade" and (cfg.combat.killcommando or cfg.combat.commandohelp) then
						tracked.grenades[n] = true
					elseif L == "Triangle" and cfg.autofarm.farmtriangulate then
						tracked.triangulate[n] = true
					elseif L == "StickBugTotem" and cfg.stickbug.destroytotems then
						tracked.totems[n] = true
					elseif (L == "Gust" or L == "TornadoInstance") and cfg.combat.killwindy then
						tracked.avoid[n] = 22
					elseif
						L == "PetalPart"
						and (cfg.autofarm.farmblooms or cfg.autofarm.farmpetals or cfg.autoquest.blooms)
					then
						tracked.petals[n] = true
					end
				end)
			)

			connections:Add(
				"particles2",
				workspace.Particles.ChildRemoved:Connect(function(n)
					local H = n.Name

					if H == "WarningDisk" then
						if n.BrickColor.Name == "Royal purple" then
							tracked.meteors[n] = nil
						end

						if n.Size.X < 10 then
							tracked.showers[n] = nil
						elseif n.Size.X > 38 then
							tracked.crabcoconuts[n] = nil
						elseif n.Size.X > 20 and n.Size.X < 40 then
							tracked.combococonuts[n] = nil
							tracked.coconuts[n] = nil
						elseif n.Size.X == 10 then
							task.wait(2)

							if tracked then
								tracked.avoid[n] = nil
							end
						end
					elseif H == "AreaRing" then
						tracked.marks[n] = nil
					elseif H == "Bubble" then
						tracked.bubbles[n] = nil
					elseif H == "Crosshair" and not state.precise then
						tracked.precise[n] = nil
					elseif H == "DustBunnyInstance" then
						tracked.fuzzbombs[n] = nil
					elseif H == "Guiding Star" then
						tracked.guiding[n] = nil
					elseif H == "Grenade" then
						tracked.grenades[n] = nil
					elseif H == "Triangle" then
						tracked.triangulate[n] = nil
					elseif H == "StickBugTotem" then
						tracked.totems[n] = nil
					elseif H == "Gust" or H == "TornadoInstance" then
						tracked.avoid[n] = nil
					elseif H == "PetalPart" then
						tracked.petals[n] = nil
					end
				end)
			)

			connections:Add(
				"petalCollected",
				ReplicatedStorage.Events.PetalCollected.OnClientEvent:Connect(function(id)
					if id == nil then
						return
					end

					for petal in pairs(tracked.petals) do
						if petal.Name == true and petal.ID == id then
							tracked.petals[petal] = nil
						end
					end
				end)
			)

			watchBalloons, watchClouds, watchDupedTokens, watchStations = require("@s/listeners/field_objects")({
				cfg = function()
					return cfg
				end,
				tracked = function()
					return tracked
				end,
				connections = connections,
			})

			watchAlerts = require("@s/features/watchers/alerts")({
				cache = function()
					return cache
				end,
				cfg = function()
					return cfg
				end,
				state = function()
					return state
				end,
				tracked = function()
					return tracked
				end,
				RunService = RunService,
				availableFields = availableFields,
				connections = connections,
				discord = discord,
				findMatch = findMatch,
				localPlayer = localPlayer,
				saveConfig = saveConfig,
			})

			watchFlames = function(enable)
				if not enable or connections:Get("flames") then
					if
						not enable
						and not cfg.face.fires
						and not cfg.autofarm.farmfires
						and not cfg.autofarm.autoscorchingstar
					then
						connections:Cancel("flames")
						connections:Cancel("flames2")
					end
				else
					connections:Add(
						"flames",
						workspace.PlayerFlames.ChildAdded:Connect(function(child)
							tracked.flames[child] = os.clock()
						end)
					)

					connections:Add(
						"flames2",
						workspace.PlayerFlames.ChildRemoved:Connect(function(child)
							tracked.flames[child] = nil
						end)
					)
				end
			end

			watchFlowers, watchBlooms = require("@s/listeners/flowers")({
				cfg = function()
					return cfg
				end,
				tracked = function()
					return tracked
				end,
				connections = connections,
			})

			watchNpcBees, watchRbcMobs = require("@s/listeners/mobs")({
				cfg = function()
					return cfg
				end,
				tracked = function()
					return tracked
				end,
				connections = connections,
			})

			findMeteor = require("@s/listeners/meteors")({
				tracked = function()
					return tracked
				end,
				currentField = function()
					return currentField
				end,
				availableFields = function()
					return availableFields
				end,
				getFieldAt = getFieldAt,
			})

			input.prepareInput = function()
				VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, localPlayer, 1)
				VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, localPlayer, 1)
				RunService.Heartbeat:Wait()
			end

			input.pressKey = function(key, hold)
				VirtualInputManager:SendKeyEvent(true, key, false, localPlayer)

				if hold then
					RunService.Heartbeat:Wait()
					RunService.Heartbeat:Wait()
				end

				VirtualInputManager:SendKeyEvent(false, key, false, localPlayer)
				RunService.Heartbeat:Wait()
			end
		end

		require("@s/core/input")(input, function()
			return secureCall
		end, function()
			return gameApi
		end, function()
			return logger
		end, function()
			return cfg
		end, localPlayer, ScreenGui, RunService, UserInputService, waitForLanding, getHumanoid, gameGui)

		require("@s/features/inventory")(inventory, function()
			return gameApi
		end, function()
			return secureCall
		end)

		local function getTimer(name)
			return cache[string.gsub(string.gsub(name, " ", ""), "'", "")]
		end

		local function setTimer(name, value)
			cache[string.gsub(string.gsub(name, " ", ""), "'", "")] = value
			saveConfig(true)
		end

		local mobCooldown

		mobCooldown = require("@s/features/combat/mob_cooldown")(getTimer, setTimer, function()
			return gameApi
		end, function()
			return secureCall
		end)

		local planterTimeLeft = require("@s/features/planters/time_left")(function()
			return cfg
		end, planterInfo, isPlanterItemConflict)

		local pathNodes = nil
		local pathLinks = nil
		local cannonLinks = nil
		local jumpLinks = nil
		local handlers = {}

		local findPath = require("@s/movement/pathfinding")(function()
			return pathNodes
		end, function()
			return pathLinks
		end)

		local walkTo = require("@s/movement/walk")(getHumanoid, distanceTo, connections, RunService)

		local useToyAt

		useToyAt = function(toyName, expectedPrompt, retried)
			local toy = workspace.Toys[toyName]

			if not (distanceTo(toy.Platform.Position) < 12) then
				if not retried then
					walkTo(toy.Platform.Position, true, 8)
					useToyAt(toyName, expectedPrompt, true)
				else
					task.wait(0.5)
					error("return", 0)
				end
			elseif input:pressActivateButton() ~= expectedPrompt then
				controls["Use Red Cannon"].Set(false)
				error("return", 0)
			else
				secureCall(gameApi.Toys, localPlayer, toy)
				task.wait(toyName == "Red Cannon" and 0.1 or 1)
			end
		end

		local setCannonPaths, setJumpPaths = require("@s/movement/shortcuts")(function()
			return state
		end, function()
			return pathLinks
		end, function()
			return cannonLinks
		end, function()
			return jumpLinks
		end)

		local goTo, goToField, buffs, pickBoostedField, tokenFilter, watchLocalFX, memoryMatch, handleAmuletPopup, autoStarAmulet, autoMoonAmulet, skipDialog
		local closePopups, claimHive, autoGiftedBasic, autoMutations, autoRoyalJelly, reportStatus, useToyTimed, farmState, nextMoveTime, tokenPriority
		local patterns, pickTarget, collectObject, collectTarget, farmStep, walkPattern, farmFor, setFacing, equipAccessory, equipCollector
		local getAggroMobs, findPlanter, planterRewards, useItems, doAntChallenge, windShrine, useBlender, useDispensers, bagPercent, shouldConvert
		local convertHoney, nightMemoryMatch

		do
			local function travelTo(to, stepLabel)
				if getHumanoid().Health == 0 then
					error("return", 0)
				end

				waitForLanding()
				state.break1 = nil
				local cannon = cfg.vars.cannon
				local path, reason = findPath(getRootPart().Position, to, cannon)

				if reason == "gift_goal" or reason == "gift_start" then
					logger.warn("Path blocked by a gift", stepLabel and "(" .. stepLabel .. ")" or nil)
					task.wait(1)
					return
				end

				if not path and distanceTo(localPlayer.SpawnPos.Value.Position, true) > 9 then
					logger.warn("No path found", stepLabel and "(" .. stepLabel .. ")" or nil)
					getHumanoid().Health = 0
					localPlayer.CharacterAdded:Wait()
					task.wait(1)
					error("return", 0)
				elseif not path then
					logger.warn("No path found", stepLabel and "(" .. stepLabel .. ")" or nil)
					task.wait(1)
					error("return", 0)
				end

				for _, waypoint in ipairs(path) do
					if not (not state.break1 and getHumanoid().Health ~= 0) then
						break
					end

					if not (waypoint.Label == "" or waypoint.Label == "Jump" or waypoint.Label == "Jump1") then
						handlers[waypoint.Label](waypoint.Position)
						continue
					end
					local position2 = getRootPart().Position
					local stuckTime = 0

					if not (waypoint.Label ~= "Jump1" or not (getHumanoid().WalkSpeed > 55)) then
						task.wait(0.1)
					end

					if waypoint.Label == "Jump" or waypoint.Label == "Jump1" then
						local now = os.clock()

						while distanceTo(waypoint.Position, true) > 4 do
							if getHumanoid().Jump then
								if os.clock() - now < 4 then
									RunService.Heartbeat:Wait()
									continue
								end
								break
							elseif getHumanoid():GetState() == Enum.HumanoidStateType.Freefall then
								if os.clock() - now < 4 then
									RunService.Heartbeat:Wait()
									continue
								end
								break
							elseif getHumanoid():GetState() == Enum.HumanoidStateType.Landed then
								if os.clock() - now < 4 then
									RunService.Heartbeat:Wait()
									continue
								end
								break
							elseif localPlayer.Character:FindFirstChild("Glider") then
								if os.clock() - now < 4 then
									RunService.Heartbeat:Wait()
									continue
								end
							end

							break
						end

						if
							distanceTo(waypoint.Position, true) > 4
							or math.abs(position2.Y - waypoint.Position.Y) > 2
						then
							disableJumpRequests()
						end
					end

					getHumanoid():MoveTo(waypoint.Position)

					while distanceTo(waypoint.Position, true) > 4 do
						if not RunService.Heartbeat:Wait() then
							break
						end

						if not (distanceTo(position2) < 0.1) then
							stuckTime = 0
						else
							stuckTime += RunService.Heartbeat:Wait()
							if stuckTime > 0.1 then
								stopMovement()
								return
							end
						end

						position2 = getRootPart().Position
					end
				end
			end

			goTo = function(target, label)
				if distanceTo(target) > 10 then
					state.stopface = true

					if UserInputService.MouseIcon == "rbxasset://textures/MouseLockedCursor.png" then
						input.prepareInput()
						input.pressKey(Enum.KeyCode.LeftShift)
					end

					travelTo(target, label)

					if distanceTo(target) > 10 then
						error("return", 0)
					else
						state.stopface = nil
					end
				end
			end

			goToField = function()
				if getFieldAt(getRootPart().Position) ~= currentField then
					state.stopface = true

					if UserInputService.MouseIcon == "rbxasset://textures/MouseLockedCursor.png" then
						input.prepareInput()
						input.pressKey(Enum.KeyCode.LeftShift)
					end

					travelTo(
						position + Vector3.new(0, 0, currentFieldName == "Coconut Field" and -10 or 0),
						currentFieldName
					)

					if getFieldAt(getRootPart().Position) ~= currentField then
						local field = getFieldAt(getRootPart().Position)
						logger.warn("Failed to move to", currentFieldName)
						logger.warn("Player field", field and field.Name or "nil")
						error("return", 0)
					else
						state.stopface = nil
					end
				end
			end

			handlers["Pineapple Patch"] = function(waypoint)
				useToyAt("Red Cannon", "Fire the Red Cannon")
				task.wait(1.85)
				input.pressKey(Enum.KeyCode.Space)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(waypoint + Vector3.new(0, 0, 20))
				task.wait(3)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(getRootPart().Position)
				waitForLanding()
			end

			handlers["Stump Field"] = function(waypoint)
				useToyAt("Red Cannon", "Fire the Red Cannon")
				task.wait(1.85)
				input.pressKey(Enum.KeyCode.Space)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(waypoint)
				task.wait(5.4)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(getRootPart().Position)
				waitForLanding()
			end

			handlers["Treat Dispenser"] = function(waypoint)
				useToyAt("Red Cannon", "Fire the Red Cannon")
				task.wait(1.6)
				input.pressKey(Enum.KeyCode.Space)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(waypoint)
				task.wait(2.3)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(getRootPart().Position)
				waitForLanding()
			end

			handlers["Badge Guild"] = function(waypoint)
				useToyAt("Red Cannon", "Fire the Red Cannon")
				task.wait(0.95)
				input.pressKey(Enum.KeyCode.Space)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(waypoint)
				task.wait(4.7)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(getRootPart().Position)
				waitForLanding()
			end

			handlers["Cactus Field"] = function(waypoint)
				useToyAt("Red Cannon", "Fire the Red Cannon")
				task.wait(0.95)
				input.pressKey(Enum.KeyCode.Space)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(waypoint)
				task.wait(2.7)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(getRootPart().Position)
				waitForLanding()
			end

			handlers["Honey Bee"] = function(waypoint)
				useToyAt("Red Cannon", "Fire the Red Cannon")
				task.wait(1.15)
				input.pressKey(Enum.KeyCode.Space)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(waypoint)
				task.wait(6)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(getRootPart().Position)
				waitForLanding()
			end

			handlers["Mythic Meteor Shower"] = function(waypoint)
				useToyAt("Red Cannon", "Fire the Red Cannon")
				task.wait(0.95)
				input.pressKey(Enum.KeyCode.Space)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(waypoint)
				waitForLanding()
			end

			handlers["Pine Tree Forest"] = function(waypoint)
				useToyAt("Red Cannon", "Fire the Red Cannon")
				task.wait(0.925)
				input.pressKey(Enum.KeyCode.Space)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(waypoint)
				task.wait(5)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(getRootPart().Position)
				waitForLanding()
			end

			handlers["Polar Bear"] = function(waypoint)
				useToyAt("Red Cannon", "Fire the Red Cannon")
				task.wait(1.2)
				input.pressKey(Enum.KeyCode.Space)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(waypoint)
				task.wait(1.4)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(getRootPart().Position)
				waitForLanding()
			end

			handlers["Pumpkin Patch"] = function(waypoint)
				useToyAt("Red Cannon", "Fire the Red Cannon")
				task.wait(0.95)
				input.pressKey(Enum.KeyCode.Space)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(waypoint)
				task.wait(3.5)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(getRootPart().Position)
				waitForLanding()
			end

			handlers["Rose Field"] = function(waypoint)
				useToyAt("Red Cannon", "Fire the Red Cannon")
				task.wait(0.55)
				input.pressKey(Enum.KeyCode.Space)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(waypoint)
				task.wait(3)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(getRootPart().Position)
				waitForLanding()
			end

			handlers.DiamondGlider = function(waypoint)
				task.wait(0.3)
				input.prepareInput()
				input.pressKey(Enum.KeyCode.Space, true)
				task.wait(0.3)
				input.prepareInput()
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(waypoint)
				task.wait(2.8)
				input.prepareInput()
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(getRootPart().Position)
				waitForLanding()
			end

			handlers.Diamond1 = function()
				input.prepareInput()
				input.pressKey(Enum.KeyCode.LeftShift)
				local currentCamera = workspace.CurrentCamera
				currentCamera.CFrame =
					CFrame.fromMatrix(currentCamera.CFrame.Position, Vector3.new(1, 0, 0), Vector3.new(0, 1, -0.5))
				task.wait(0.2)
				input.prepareInput()
				input.pressKey(Enum.KeyCode.LeftShift)
				task.wait(0.2)
				input.prepareInput()
				input.pressKey(Enum.KeyCode.Space, true)
				task.wait(0.45)
				input.prepareInput()
				input.pressKey(Enum.KeyCode.Space)
				task.wait(0.4)
				input.prepareInput()
				input.pressKey(Enum.KeyCode.Space)
				waitForLanding()
			end

			handlers.Diamond2 = function()
				input.prepareInput()
				input.pressKey(Enum.KeyCode.LeftShift)
				local currentCamera = workspace.CurrentCamera
				currentCamera.CFrame =
					CFrame.fromMatrix(currentCamera.CFrame.Position, Vector3.new(1, 0, 0), Vector3.new(0, 1, -0.5))
				task.wait(0.2)
				input.prepareInput()
				input.pressKey(Enum.KeyCode.LeftShift)
				task.wait(0.2)
				input.prepareInput()
				input.pressKey(Enum.KeyCode.Space, true)
				task.wait(0.4)
				input.prepareInput()
				input.pressKey(Enum.KeyCode.Space)
				task.wait(0.5)
				input.prepareInput()
				input.pressKey(Enum.KeyCode.Space)
				waitForLanding()
			end

			handlers.Diamond3 = function()
				input.prepareInput()
				input.pressKey(Enum.KeyCode.LeftShift)
				local currentCamera = workspace.CurrentCamera
				currentCamera.CFrame =
					CFrame.fromMatrix(currentCamera.CFrame.Position, Vector3.new(1, 0, 0), Vector3.new(0, 1, -0.5))
				task.wait(0.2)
				input.prepareInput()
				input.pressKey(Enum.KeyCode.LeftShift)
				task.wait(0.2)
				input.prepareInput()
				input.pressKey(Enum.KeyCode.Space, true)
				task.wait(0.4)
				input.prepareInput()
				input.pressKey(Enum.KeyCode.Space)
				task.wait(0.4)
				input.prepareInput()
				input.pressKey(Enum.KeyCode.Space)
				waitForLanding()
			end

			handlers.Diamond4 = function()
				walkTo(Vector3.new(-340, 132, -378), true, 5)
				input.prepareInput()
				input.pressKey(Enum.KeyCode.LeftShift)
				local currentCamera = workspace.CurrentCamera
				currentCamera.CFrame =
					CFrame.fromMatrix(currentCamera.CFrame.Position, Vector3.new(1, 0, 0), Vector3.new(0, -1, -0.5))
				task.wait(0.2)
				input.prepareInput()
				input.pressKey(Enum.KeyCode.LeftShift)
				task.wait(0.2)
				input.prepareInput()
				input.pressKey(Enum.KeyCode.Space, true)
				task.wait(0.4)
				input.prepareInput()
				input.pressKey(Enum.KeyCode.Space)
				task.wait(0.4)
				input.prepareInput()
				input.pressKey(Enum.KeyCode.Space)
				waitForLanding()
			end

			handlers.Diamond5 = function()
				input.prepareInput()
				input.pressKey(Enum.KeyCode.LeftShift)
				local currentCamera = workspace.CurrentCamera
				currentCamera.CFrame =
					CFrame.fromMatrix(currentCamera.CFrame.Position, Vector3.new(1, 0, 0), Vector3.new(0, -1, -0.5))
				task.wait(0.2)
				input.prepareInput()
				input.pressKey(Enum.KeyCode.LeftShift)
				task.wait(0.2)
				input.prepareInput()
				input.pressKey(Enum.KeyCode.Space, true)
				task.wait(0.4)
				input.prepareInput()
				input.pressKey(Enum.KeyCode.Space)
				task.wait(0.5)
				input.prepareInput()
				input.pressKey(Enum.KeyCode.Space)
				waitForLanding()
			end

			handlers.Diamond6 = function()
				input.prepareInput()
				input.pressKey(Enum.KeyCode.LeftShift)
				local currentCamera = workspace.CurrentCamera
				currentCamera.CFrame =
					CFrame.fromMatrix(currentCamera.CFrame.Position, Vector3.new(1, 0, 0), Vector3.new(0, -1, -0.5))
				task.wait(0.2)
				input.prepareInput()
				input.pressKey(Enum.KeyCode.LeftShift)
				task.wait(0.2)
				input.prepareInput()
				input.pressKey(Enum.KeyCode.Space, true)
				task.wait(0.45)
				input.prepareInput()
				input.pressKey(Enum.KeyCode.Space)
				task.wait(0.4)
				input.prepareInput()
				input.pressKey(Enum.KeyCode.Space)
				waitForLanding()
			end

			handlers.Drop = function()
				task.wait(0.5)
				waitForLanding()
			end

			handlers.Wait = function(waypoint)
				task.wait(0.2)
				getHumanoid():MoveTo(waypoint)
				task.wait(0.2)
				getHumanoid():MoveTo(waypoint + Vector3.new(0, 0, 2))
				task.wait(0.2)
			end

			handlers["Glue Dispenser"] = function(target)
				if distanceTo(target) > 500 then
					goTo(
						workspace.Toys["Gummy Bee Claimer"].Platform.Position + Vector3.new(-2, 0, 8),
						"Gummy Bee Claimer"
					)

					if cfg.vars.movement == "Tween" then
						task.wait(0.2)
					end

					waitForLanding()
					disableJumpRequests()
					task.wait(1)
					inventory:Use("Gumdrops")
					local now = os.clock()

					while distanceTo(target) > 500 and os.clock() - now < 4 do
						RunService.Heartbeat:Wait()
					end

					if distanceTo(target) > 500 then
						error("return", 0)
					end
				end

				walkTo(target, true, 10)
			end

			handlers.MultiJump = function(target)
				local now = os.clock()

				while distanceTo(target, true) > 8 do
					if not RunService.Heartbeat:Wait() then
						break
					end

					if os.clock() - now > 2 or getHumanoid().Health == 0 then
						error("return", 0)
					else
						getHumanoid():MoveTo(target)
						local y = target.Y

						if math.abs(getRootPart().Position.Y - y) > 2 then
							disableJumpRequests()
						end
					end
				end
			end

			handlers.CoconutJump = function(target)
				local now = os.clock()

				while true do
					local heartbeat

					if distanceTo(target, true) > 4 then
						heartbeat = RunService.Heartbeat

						if heartbeat:Wait() then
							if os.clock() - now > 2 or getHumanoid().Health == 0 then
								error("return", 0)
							else
								getHumanoid():MoveTo(target)
								disableJumpRequests()
							end

							continue
						end

						break
					end

					local y = target.Y

					if math.abs(getRootPart().Position.Y - y) > 2 then
						heartbeat = RunService.Heartbeat

						if heartbeat:Wait() then
							if os.clock() - now > 2 or getHumanoid().Health == 0 then
								error("return", 0)
							else
								getHumanoid():MoveTo(target)
								disableJumpRequests()
							end

							continue
						end
					end

					break
				end
			end

			handlers.KingBeetle = function()
				if not workspace.Decorations.Misc:FindFirstChild("Blue Flower 5") then
					walkTo(Vector3.new(219, 2, 125), true, 0)
					task.wait(0.35)
					disableJumpRequests()
					walkTo(Vector3.new(219, 2, 150), true)
				else
					walkTo(Vector3.new(227, 2, 120), true, 0)
					task.wait(0.35)
					disableJumpRequests()
					walkTo(Vector3.new(219, 18, 132), true)
					walkTo(Vector3.new(219, 2, 150), true)
				end
			end

			handlers.Night = function(waypoint)
				task.wait(0.25)
				disableJumpRequests()
				getHumanoid():MoveTo(waypoint)
				task.wait(1)
			end

			handlers.BluePortal = function()
				useToyAt("Blue Portal", "Enter the Portal")
			end

			handlers.RedPortal = function()
				useToyAt("Red Portal", "Enter the Portal")
			end

			handlers.BlueCannon = function()
				useToyAt("Blue Cannon", "Fire the Blue Cannon")
			end

			handlers.YellowCannon = function()
				useToyAt("Yellow Cannon", "Fire the Yellow Cannon")
			end

			handlers.Slingshot = function()
				useToyAt("Slingshot", "Use the Slingshot")
			end

			cannonLinks = require("@s/movement/mesh_data/cannon_links")()

			pathLinks = require("@s/movement/mesh_data/path_links")()

			jumpLinks = require("@s/movement/mesh_data/jump_links")()

			removelinks = require("@s/movement/mesh_data/remove_links")()

			pathNodes = require("@s/movement/mesh_data/path_nodes")()

			handlers["20BeeGate"] = function(waypoint)
				useToyAt("Red Cannon", "Fire the Red Cannon")
				task.wait(0.6)
				input.pressKey(Enum.KeyCode.Space)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(waypoint)
				task.wait(5)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(getRootPart().Position)
				waitForLanding()
			end

			handlers["Bamboo Field"] = function(waypoint)
				useToyAt("Red Cannon", "Fire the Red Cannon")
				task.wait(1.25)
				input.pressKey(Enum.KeyCode.Space)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(waypoint)
				task.wait(2)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(getRootPart().Position)
				waitForLanding()
			end

			handlers["Blue Flower Field"] = function(waypoint)
				useToyAt("Red Cannon", "Fire the Red Cannon")
				task.wait(0.7)
				input.pressKey(Enum.KeyCode.Space)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(waypoint)
				task.wait(3.3)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(getRootPart().Position)
				waitForLanding()
			end

			handlers["Blue HQ"] = function(waypoint)
				useToyAt("Red Cannon", "Fire the Red Cannon")
				task.wait(0.7)
				input.pressKey(Enum.KeyCode.Space)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(waypoint)
				task.wait(4.4)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(getRootPart().Position)
				waitForLanding()
			end

			handlers["Brown Bear"] = function(waypoint)
				useToyAt("Red Cannon", "Fire the Red Cannon")
				task.wait(1.4)
				input.pressKey(Enum.KeyCode.Space)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(waypoint)
				task.wait(6)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(getRootPart().Position)
				waitForLanding()
			end

			handlers["Clover Field"] = function(waypoint)
				useToyAt("Red Cannon", "Fire the Red Cannon")
				task.wait(0.5)
				input.pressKey(Enum.KeyCode.Space)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(waypoint)
				task.wait(4)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(getRootPart().Position)
				waitForLanding()
			end

			handlers["Mountain Top Field"] = function()
				useToyAt("Red Cannon", "Fire the Red Cannon")
				task.wait(2.25)
			end

			handlers["Spider Field"] = function(waypoint)
				useToyAt("Red Cannon", "Fire the Red Cannon")
				task.wait(0.9)
				input.pressKey(Enum.KeyCode.Space)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(waypoint)
				task.wait(0.3)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(getRootPart().Position)
				waitForLanding()
			end

			handlers["Star Hall"] = function(waypoint)
				useToyAt("Red Cannon", "Fire the Red Cannon")
				task.wait(0.75)
				input.pressKey(Enum.KeyCode.Space)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(waypoint)
				task.wait(4.15)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(getRootPart().Position)
				waitForLanding()
			end

			handlers["Strawberry Field"] = function(waypoint)
				useToyAt("Red Cannon", "Fire the Red Cannon")
				task.wait(0.7)
				input.pressKey(Enum.KeyCode.Space)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(waypoint)
				task.wait(1.8)
				input.pressKey(Enum.KeyCode.Space)
				getHumanoid():MoveTo(getRootPart().Position)
				waitForLanding()
			end

			buffs = {}

			do
				local fieldByImage = {
					["rbxassetid://2908769047"] = "Dandelion Field",
					["rbxassetid://2908769405"] = "Sunflower Field",
					["rbxassetid://2908769124"] = "Mushroom Field",
					["rbxassetid://2908768973"] = "Clover Field",
					["rbxassetid://2908768899"] = "Blue Flower Field",
					["rbxassetid://2908768829"] = "Bamboo Field",
					["rbxassetid://2908769301"] = "Spider Field",
					["rbxassetid://2908769330"] = "Strawberry Field",
					["rbxassetid://2908769153"] = "Pineapple Patch",
					["rbxassetid://2908769372"] = "Stump Field",
					["rbxassetid://2908768937"] = "Cactus Field",
					["rbxassetid://2908769220"] = "Pumpkin Patch",
					["rbxassetid://2908769190"] = "Pine Tree Forest",
					["rbxassetid://2908818982"] = "Rose Field",
					["rbxassetid://2908769086"] = "Mountain Top Field",
					["rbxassetid://2908769010"] = "Coconut Field",
					["http://www.roblox.com/asset/?id=3835712489"] = "Pepper Patch",
				}

				local buffIcons = {}

				for _, child in ipairs(localPlayer.PlayerGui.ScreenGui:GetChildren()) do
					if child.Name == "TileGrid" then
						table.insert(buffIcons, child)
					end
				end

				table.sort(buffIcons, function(entryA, entryB)
					return entryA.AbsolutePosition.Y < entryB.AbsolutePosition.Y
				end)

				state.boostsgrid = buffIcons[1]
				state.passivesgrid = buffIcons[3] or buffIcons[2]
				buffs.Materials = {}
				buffs.Fields = {}
				buffs.Nectar = {}
				buffs.Graph = {}
				buffs.Winds = {}

				local buffKeys = {
					["1442863423"] = "blueboost",
					["1442859163"] = "redboost",
					["65867881"] = "haste",
					["1629649299"] = "focus",
					["1442725244"] = "bombcombo",
					["8083447646"] = "balloonaura",
					["2000457501"] = "inspire",
					["2499514197"] = "honeymark",
					["2499540966"] = "pollenmark",
					["6077288982"] = "festivemark",
					["253828517"] = "melody",
					["3080919019"] = "jbshare",
					["5101691186"] = "guiding",
					["247421299"] = "clock",
					["7052520309"] = "tideblessing",
					["4866023853"] = "mondo",
					["8173559749"] = "precisemark",
				}

				local materialKeys = {
					["3835877932"] = "TropicalDrink",
					["2495936060"] = "BlueExtract",
					["2495935291"] = "RedExtract",
					["2314214749"] = "Stinger",
					["2584584968"] = "Enzymes",
					["2504978518"] = "Glue",
					["2545746569"] = "Oil",
				}

				local nectarKeys = {
					["8137322789"] = "Comforting",
					["8137317537"] = "Motivating",
					["8137320184"] = "Satisfying",
					["8137318809"] = "Refreshing",
					["8137321630"] = "Invigorating",
				}

				local ignoredBuffIds = {
					"1472425802",
					"1472580249",
					"1472532912",
					"1472491940",
					"1837410537",
					"2032949183",
					"1489734171",
				}

				connections:Add(
					"boosts",
					state.boostsgrid.ChildAdded:Connect(function(child)
						if child:FindFirstChild("BG") then
							if child.BG:FindFirstChild("Icon") then
								local image = child.BG.Icon.Image
								local iconId = string.match(image, "%d+")
								local buffKey = buffKeys[iconId]
								local materialKey = materialKeys[iconId]
								local nectarKey = nectarKeys[iconId]

								if
									not (iconId ~= "7052520309" or not string.find(child.BG.Text.Text, "%", 1, true))
								then
									buffs["Tidal Surge"] = true
								elseif iconId == "5144723635" then
									buffs.BubbleBloat = child.BG.Bar
									buffs.Graph.bloat = child.BG.Text
								elseif table.find(ignoredBuffIds, iconId) then
									buffs.Bear = true
									buffs.Graph.bear = child.BG.Text
								elseif iconId == "5101328809" then
									buffs["Pop Star Aura"] = true
									buffs.Graph.popstar = child.BG.Text
								elseif iconId == "5101329167" then
									buffs["Scorching Star Aura"] = child.BG.Text
									buffs.Graph.scorchingstar = child.BG.Text
								elseif iconId == "5101329457" then
									buffs["Gummy Star Aura"] = true
									buffs.Graph.gummystar = child.BG.Text
								elseif iconId == "1472256444" then
									buffs.BabyLove = true
									buffs.Graph.babylove = child.BG.Text
								elseif iconId == "8172818074" then
									buffs.Precision = { Text = child.BG.Text, Percent = child.BG.Bar }
									buffs.Graph.precision = child.BG.Text
								elseif iconId == "15460474729" then
									buffs.PuffBlessing = { Text = child.BG.Text, Percent = child.BG.Bar }
								elseif iconId == "6299503651" then
									buffs.NymphBlessing = { Text = child.BG.Text, Percent = child.BG.Bar }
								elseif iconId == "8083443467" then
									buffs.Balloon = { Text = child.BG.Text, Percent = child.BG.Bar }
									buffs.Graph.blessing = child.BG.Text
								elseif iconId == "6077286858" then
									buffs.ReindeerFetch = { Text = child.BG.Text, Percent = child.BG.Bar }
									buffs.Graph.reindeerfetch = child.BG.Text
								elseif iconId == "247422112" then
									buffs.PolarBear = child.BG.Text
								elseif iconId == "3809516302" or iconId == "3582501342" then
									buffs.Cloud = child.BG.Bar
								elseif
									not (iconId ~= "4097473201" or not string.find(child.BG.Text.Text, ".", 1, true))
								then
									buffs.Flame = child.BG.Bar
									buffs.Graph.flameheat = child.BG.Text
								elseif iconId == "15943639398" then
									buffs["Sticker Stacker"] = true
								elseif iconId == "1838129169" then
									buffs.UnlimitedGumdrops = true
								elseif iconId == "2652424740" then
									buffs.FestiveBlessing = true
								elseif iconId == "2060626811" then
									buffs.AntChallenge = true
								elseif iconId == "6087969886" then
									buffs.CoolBreeze = true
								elseif buffKey then
									buffs.Graph[buffKey] = child.BG.Text
								elseif materialKey then
									buffs.Materials[materialKey] = true
								elseif nectarKey then
									buffs.Nectar[nectarKey] = child.BG.Bar
								elseif child.BG.Bar.BackgroundColor3 ~= Color3.fromRGB(255, 228, 81) then
									if child.BG.Bar.BackgroundColor3 == Color3.fromRGB(231, 248, 255) then
										local winds = buffs.Winds
										local windField = fieldByImage[image]
										local tonumber_ = tonumber
										local amountText = string.gsub(child.BG.Text.Text, "x", "")
										winds[windField] = tonumber_(amountText) or 1
									end
								else
									buffs.Fields[fieldByImage[image]] = { Text = child.BG.Text, Percent = child.BG.Bar }
								end
							end
						end
					end)
				)

				connections:Add(
					"boosts2",
					state.boostsgrid.ChildRemoved:Connect(function(child)
						if child:FindFirstChild("BG") then
							if child.BG:FindFirstChild("Icon") then
								local image = child.BG.Icon.Image
								local iconId = string.match(image, "%d+")
								local buffKey = buffKeys[iconId]
								local materialKey = materialKeys[iconId]
								local nectarKey = nectarKeys[iconId]

								if
									not (iconId ~= "7052520309" or not string.find(child.BG.Text.Text, "%", 1, true))
								then
									buffs["Tidal Surge"] = nil
								elseif iconId == "5144723635" then
									buffs.BubbleBloat = nil
									buffs.Graph.bloat = nil
								elseif table.find(ignoredBuffIds, iconId) then
									buffs.Bear = nil
									buffs.Graph.bear = nil
								elseif iconId == "5101328809" then
									buffs["Pop Star Aura"] = nil
									buffs.Graph.popstar = nil
								elseif iconId == "5101329167" then
									buffs["Scorching Star Aura"] = nil
									buffs.Graph.scorchingstar = nil
								elseif iconId == "5101329457" then
									buffs["Gummy Star Aura"] = nil
									buffs.Graph.gummystar = nil
								elseif iconId == "1472256444" then
									buffs.BabyLove = nil
									buffs.Graph.babylove = nil
								elseif iconId == "8172818074" then
									buffs.Precision = nil
									buffs.Graph.precision = nil
								elseif iconId == "15460474729" then
									buffs.PuffBlessing = nil
								elseif iconId == "6299503651" then
									buffs.NymphBlessing = nil
								elseif iconId == "8083443467" then
									buffs.Balloon = nil
									buffs.Graph.blessing = nil
								elseif iconId == "6077286858" then
									buffs.ReindeerFetch = nil
									buffs.Graph.reindeerfetch = nil
								elseif iconId == "247422112" then
									buffs.PolarBear = nil
								elseif iconId == "3809516302" or iconId == "3582501342" then
									buffs.Cloud = nil
								elseif
									not (iconId ~= "4097473201" or not string.find(child.BG.Text.Text, ".", 1, true))
								then
									buffs.Flame = nil
									buffs.Graph.flameheat = nil
								elseif iconId == "15943639398" then
									buffs["Sticker Stacker"] = nil
								elseif iconId == "1838129169" then
									buffs.UnlimitedGumdrops = nil
								elseif iconId == "2652424740" then
									buffs.FestiveBlessing = nil
								elseif iconId == "2060626811" then
									buffs.AntChallenge = nil
								elseif iconId == "6087969886" then
									buffs.CoolBreeze = nil
								elseif buffKey then
									buffs.Graph[buffKey] = nil
								elseif materialKey then
									buffs.Materials[materialKey] = nil
								elseif nectarKey then
									buffs.Nectar[nectarKey] = nil
								elseif child.BG.Bar.BackgroundColor3 ~= Color3.fromRGB(255, 228, 81) then
									if child.BG.Bar.BackgroundColor3 == Color3.fromRGB(231, 248, 255) then
										buffs.Winds[fieldByImage[image]] = nil
									end
								else
									buffs.Fields[fieldByImage[image]] = nil
								end
							end
						end
					end)
				)

				for _, child in ipairs(state.boostsgrid:GetChildren()) do
					if child:FindFirstChild("BG") then
						if child.BG:FindFirstChild("Icon") then
							local image = child.BG.Icon.Image
							local iconId = string.match(image, "%d+")
							local buffKey = buffKeys[iconId]
							local materialKey = materialKeys[iconId]
							local nectarKey = nectarKeys[iconId]

							if not (iconId ~= "7052520309" or not string.find(child.BG.Text.Text, "%", 1, true)) then
								buffs["Tidal Surge"] = true
							elseif iconId == "5144723635" then
								buffs.BubbleBloat = child.BG.Bar
								buffs.Graph.bloat = child.BG.Text
							elseif table.find(ignoredBuffIds, iconId) then
								buffs.Bear = true
								buffs.Graph.bear = child.BG.Text
							elseif iconId == "5101328809" then
								buffs["Pop Star Aura"] = true
								buffs.Graph.popstar = child.BG.Text
							elseif iconId == "5101329167" then
								buffs["Scorching Star Aura"] = child.BG.Text
								buffs.Graph.scorchingstar = child.BG.Text
							elseif iconId == "5101329457" then
								buffs["Gummy Star Aura"] = true
								buffs.Graph.gummystar = child.BG.Text
							elseif iconId == "1472256444" then
								buffs.BabyLove = true
								buffs.Graph.babylove = child.BG.Text
							elseif iconId == "8172818074" then
								buffs.Precision = { Text = child.BG.Text, Percent = child.BG.Bar }
								buffs.Graph.precision = child.BG.Text
							elseif iconId == "15460474729" then
								buffs.PuffBlessing = { Text = child.BG.Text, Percent = child.BG.Bar }
							elseif iconId == "6299503651" then
								buffs.NymphBlessing = { Text = child.BG.Text, Percent = child.BG.Bar }
							elseif iconId == "8083443467" then
								buffs.Balloon = { Text = child.BG.Text, Percent = child.BG.Bar }
								buffs.Graph.blessing = child.BG.Text
							elseif iconId == "6077286858" then
								buffs.ReindeerFetch = { Text = child.BG.Text, Percent = child.BG.Bar }
								buffs.Graph.reindeerfetch = child.BG.Text
							elseif iconId == "247422112" then
								buffs.PolarBear = child.BG.Text
							elseif iconId == "3809516302" or iconId == "3582501342" then
								buffs.Cloud = child.BG.Bar
							elseif
								not (iconId ~= "4097473201" or not string.find(child.BG.Text.Text, ".", 1, true))
							then
								buffs.Flame = child.BG.Bar
								buffs.Graph.flameheat = child.BG.Text
							elseif iconId == "15943639398" then
								buffs["Sticker Stacker"] = true
							elseif iconId == "1838129169" then
								buffs.UnlimitedGumdrops = true
							elseif iconId == "2652424740" then
								buffs.FestiveBlessing = true
							elseif iconId == "2060626811" then
								buffs.AntChallenge = true
							elseif iconId == "6087969886" then
								buffs.CoolBreeze = true
							elseif buffKey then
								buffs.Graph[buffKey] = child.BG.Text
							elseif materialKey then
								buffs.Materials[materialKey] = true
							elseif nectarKey then
								buffs.Nectar[nectarKey] = child.BG.Bar
							elseif child.BG.Bar.BackgroundColor3 ~= Color3.fromRGB(255, 228, 81) then
								if child.BG.Bar.BackgroundColor3 == Color3.fromRGB(231, 248, 255) then
									local imageField = fieldByImage[image]

									if imageField then
										local winds = buffs.Winds
										local amountText = string.gsub(child.BG.Text.Text, "x", "")
										winds[imageField] = tonumber(amountText) or 1
									end
								end
							else
								local imageField = fieldByImage[image]

								if imageField then
									buffs.Fields[imageField] = { Text = child.BG.Text, Percent = child.BG.Bar }
								end
							end
						end
					end
				end
			end

			pickBoostedField = require("@s/features/boosted_fields")({
				buffs = function()
					return buffs
				end,
				cache = function()
					return cache
				end,
				cfg = function()
					return cfg
				end,
				inventory = function()
					return inventory
				end,
				logger = function()
					return logger
				end,
				monsterSpawners = function()
					return monsterSpawners
				end,
				state = function()
					return state
				end,
				toyUse = function()
					return toyUse
				end,
				goToField = goToField,
				mobCooldown = mobCooldown,
				saveConfig = saveConfig,
				setField = setField,
			})

			tokenFilter, watchLocalFX = require("@s/listeners/local_fx")({
				tracked = function()
					return tracked
				end,
				cfg = function()
					return cfg
				end,
				state = function()
					return state
				end,
				gameApi = function()
					return gameApi
				end,
				secureCall = function()
					return secureCall
				end,
				questData = function()
					return questData
				end,
				buffs = function()
					return buffs
				end,
				discord = discord,
				threads = threads,
				ReplicatedStorage = ReplicatedStorage,
				localPlayer = localPlayer,
				RunService = RunService,
				threadCount = function()
					return threadCount
				end,
				setThreadCount = function(value)
					threadCount = value
				end,
			})

			memoryMatch = require("@s/features/memory_match")(function()
				return gameApi
			end, function()
				return logger
			end, function()
				return secureCall
			end, RunService, gameGui)

			handleAmuletPopup, autoStarAmulet, autoMoonAmulet = require("@s/features/amulets/automation")({
				cfg = function()
					return cfg
				end,
				gameApi = function()
					return gameApi
				end,
				logger = function()
					return logger
				end,
				secureCall = function()
					return secureCall
				end,
				state = function()
					return state
				end,
				ui = function()
					return ui
				end,
				HttpService = HttpService,
				RunService = RunService,
				controls = controls,
				gameGui = gameGui,
				getUrl = getUrl,
				goTo = goTo,
				input = input,
				localPlayer = localPlayer,
			})

			skipDialog = function(dialog, v120, pickFirstOption)
				local optionFrame = dialog.OptionFrame
				local now = os.clock()

				while not (not dialog.Visible or not (os.clock() - now < 20)) do
					if not optionFrame.Visible then
						local incrementDialogue = localPlayer.PlayerGui.Camera.Controllers.NPC.IncrementDialogue
						secureCall(incrementDialogue.Invoke, incrementDialogue)
						RunService.Heartbeat:Wait()
					else
						input:pressButton(
							pickFirstOption and optionFrame.Option1
								or optionFrame.Option3.Visible and optionFrame.Option3
								or optionFrame.Option2.Visible and optionFrame.Option2
								or optionFrame.Option1,
							true,
							true
						)
					end
				end
			end

			closePopups = function()
				local dialog = gameGui.Dialog
				local beeStats = localPlayer.PlayerGui.ScreenGui.BeeStats
				local beePopUp = localPlayer.PlayerGui.ScreenGui.BeePopUp
				local windShrineGui = localPlayer.PlayerGui.ScreenGui.WindShrineGui
				local questionBox = localPlayer.PlayerGui.ScreenGui.QuestionBox
				local quantityBox = localPlayer.PlayerGui.ScreenGui.QuantityBox

				if dialog.Visible then
					skipDialog(dialog)
				end

				if windShrineGui.Visible then
					local cancelButton = windShrineGui.Box.CancelButton

					while windShrineGui.Visible do
						input:pressButton(cancelButton, true, true)
					end

					local now = os.clock()

					while not dialog.Visible and os.clock() - now < 2 do
						RunService.Heartbeat:Wait()
					end

					if dialog.Visible then
						skipDialog(dialog)
					end
				end

				if questionBox.Visible then
					local noButton = questionBox.Box.NoButton

					while questionBox.Visible do
						input:pressButton(noButton, true, true)
					end
				end

				if quantityBox.Visible then
					local cancelButton = quantityBox.Box.CancelButton

					while quantityBox.Visible do
						input:pressButton(cancelButton, true, true)
					end
				end

				if beeStats.Visible then
					secureCall(require(ReplicatedStorage.Gui.BeeInspector).Close)

					while not (not beeStats.Visible or not (beeStats.AbsoluteSize.X > 10)) do
						RunService.Heartbeat:Wait()
					end
				end

				if beePopUp.Visible then
					secureCall(require(ReplicatedStorage.Gui.BeePopUp).Close)

					while not (not beePopUp.Visible or not (beePopUp.AbsoluteSize.X > 10)) do
						RunService.Heartbeat:Wait()
					end
				end

				if localPlayer.PlayerGui.ScreenGui.RewardsPopUp.Visible then
					handleAmuletPopup()
				end

				local minigameLayer = gameGui.MinigameLayer

				if buffs.AntChallenge then
					getHumanoid().Health = 0
					localPlayer.CharacterAdded:Wait()
					task.wait(1)
				end

				if minigameLayer.Visible then
					for _, child in ipairs(minigameLayer:GetChildren()) do
						local GuiGrid = child:FindFirstChild("GuiGrid")

						if
							not (
								not GuiGrid
								or child.Position.Y.Scale == 1
								or not child:FindFirstChild("ChancesFrame")
								or child.ChancesFrame.CountLabel.Text == "0"
							)
						then
							for _, child2 in ipairs(GuiGrid:GetChildren()) do
								if child2:FindFirstChild("MemoryMatchGuiSlot") then
									memoryMatch:Do(child, child2, child2:GetChildren())
									break
								end
							end
						end
					end
				end
			end

			local function claimHiveSlot(slotIndex)
				local hive = workspace.Honeycombs:FindFirstChild("Hive" .. slotIndex)

				if not (not hive or hive.Owner.Value) then
					for i = 1, 4 do
						if pcall(goTo, hive.patharrow.Base.Position, "Hive") then
							break
						end

						if i ~= 4 then
							continue
						end
						return
					end

					if input:pressActivateButton() == "Claim Hive" then
						input:pressActivateButton(true)
						local now = os.clock()

						while not localPlayer:FindFirstChild("Honeycomb") and os.clock() - now < 2 do
							RunService.Heartbeat:Wait()
						end
					end
				end
			end

			claimHive = function()
				if _G.disablehive then
					state.bees = 35
					return
				end

				while not localPlayer:FindFirstChild("Honeycomb") and cfg do
					if not RunService.Heartbeat:Wait() then
						break
					end

					if not _G.hive then
						for i = 6, 1, -1 do
							if not localPlayer:FindFirstChild("Honeycomb") then
								claimHiveSlot(i)
								continue
							end
							break
						end
					else
						claimHiveSlot(_G.hive)

						if not localPlayer:FindFirstChild("Honeycomb") then
							for i = 1, 6 do
								if not localPlayer:FindFirstChild("Honeycomb") then
									claimHiveSlot(i)
									continue
								end
								break
							end
						end
					end
				end

				while localPlayer.SpawnPos.Value.Position.Y < 0 do
					RunService.Heartbeat:Wait()
				end

				if not cfg then
					return
				end
				state.hive = localPlayer.Honeycomb.Value
				local gates = workspace.Gates
				local gate35 = gates:FindFirstChild("35 Bee Gate")
				local gate30 = gates:FindFirstChild("30 Bee Gate")
				local gate25 = gates:FindFirstChild("25 Bee Gate")
				local gate20 = gates:FindFirstChild("20 Bee Gate")
				local gate15 = gates:FindFirstChild("15 Bee Gate")
				local gate10 = gates:FindFirstChild("10 Bee Gate")
				local gate5 = gates:FindFirstChild("5 Bee Gate")
				local DapperShop = gates:FindFirstChild("Dapper Shop")
				local BlueHQGate = gates:FindFirstChild("Blue HQ Gate")
				local RedHQGate = gates:FindFirstChild("Red HQ Gate")

				if not (not DapperShop or DapperShop.Door.CanCollide) then
					state.dapper = true
				end

				if not (not BlueHQGate or BlueHQGate.Door.CanCollide) then
					state.bluehq = true
				end

				if not (not RedHQGate or RedHQGate.Door.CanCollide) then
					state.redhq = true
				end

				if not (not gate35 or gate35.Door.CanCollide) then
					state.bees = 35
				elseif not (not gate30 or gate30.Door.CanCollide) then
					state.bees = 30
				elseif not (not gate25 or gate25.Door.CanCollide) then
					state.bees = 25
				elseif not (not gate20 or gate20.Door.CanCollide) then
					state.bees = 20
				elseif not (not gate15 or gate15.Door.CanCollide) then
					state.bees = 15
				elseif not gate10 or gate10.Door.CanCollide then
					if not gate5 or gate5.Door.CanCollide then
						state.bees = 0
					else
						state.bees = 5
					end
				else
					state.bees = 10
				end
			end

			autoGiftedBasic, autoMutations, autoRoyalJelly = require("@s/features/hive/auto_bees")({
				cfg = function()
					return cfg
				end,
				state = function()
					return state
				end,
				ui = function()
					return ui
				end,
				gameApi = function()
					return gameApi
				end,
				inventory = function()
					return inventory
				end,
				logger = function()
					return logger
				end,
				secureCall = function()
					return secureCall
				end,
				RunService = RunService,
				controls = controls,
				distanceTo = distanceTo,
				goTo = goTo,
				localPlayer = localPlayer,
				locations = locations,
			})

			reportStatus = require("@s/integrations/discord/integration")({
				honeyStats = function()
					return honeyStats
				end,
				cfg = function()
					return cfg
				end,
				state = function()
					return state
				end,
				buffs = function()
					return buffs
				end,
				tracked = function()
					return tracked
				end,
				gameApi = function()
					return gameApi
				end,
				logger = function()
					return logger
				end,
				monsterSpawners = function()
					return monsterSpawners
				end,
				secureCall = function()
					return secureCall
				end,
				inventory = function()
					return inventory
				end,
				remoteData = function()
					return remoteData
				end,
				questData = function()
					return questData
				end,
				discord = discord,
				getUrl = getUrl,
				HttpService = HttpService,
				localPlayer = localPlayer,
				formatNumber = formatNumber,
				formatTime = formatTime,
				planterInfo = planterInfo,
				planterTimeLeft = planterTimeLeft,
				mobCooldown = mobCooldown,
				deepCopy = deepCopy,
				threads = threads,
				isPlanterItemConflict = isPlanterItemConflict,
				ReplicatedStorage = ReplicatedStorage,
			})

			local function findEggTile(eggGui, eggImage)
				for _, child in ipairs(eggGui.EggsBox.EggsFrame:GetChildren()) do
					if child.Name ~= "GuiTile" then
						continue
					end
					local objCard = child.StageGrow.StagePop.StageFlip.ObjCard
					if objCard.ObjContent.ObjImage.Image ~= eggImage then
						continue
					end

					if objCard.ObjContent.ObjImage.ImageTransparency ~= 0 then
						continue
					end
					return objCard.ObjButton
				end
			end

			do
				local function stickerPrinter(name)
					if not getTimer(name) then
						local printerTime = gameApi:Cache({ "SystemTimes", "StickerPrinter" })
						if not (not printerTime or not (workspace:GetServerTimeNow() - printerTime <= 3600)) then
							setTimer(name, os.time() + (3600 - (workspace:GetServerTimeNow() - printerTime)))
							return
						end
					end

					local selectedCount = 0
					local eggType = nil

					if cfg.toys.printereggs then
						for k in pairs(cfg.toys.printereggs) do
							selectedCount += 1
						end
					end

					if selectedCount == 0 then
						controls["Auto Sticker Printer"].Set(false)
						ui.Notify("Auto Sticker Printer", "No egg types selected")
						return
					end

					local inventoryItems = inventory:Fetch()

					for k in pairs(cfg.toys.printereggs) do
						if inventoryItems[k] then
							eggType = k
							break
						end
					end

					if not eggType then
						setTimer(name, os.time() + 300)
						return
					end
					reportStatus(3)
					logger.log("Doing Sticker Printer (" .. eggType .. ")")
					goTo(workspace.Toys[name].Platform.Position, name)
					gameApi:Event("StickerPrinterActivate", eggType)
					task.wait(0.5)
					setTimer(name, os.time() + 3608)
					task.wait(8)
					input:closeEggMenu()
				end

				useToyTimed = function(label)
					local ok = not toyUse.time[label]

					if not ok then
						local lastUse = toyUse.time[label]
						ok = not (os.clock() - lastUse < 300)
					end

					if ok then
						if cfg.toys.stackmethod ~= "Tickets" or inventory:Has({ Ticket = 25 }) then
							if cfg.toys.stackmethod ~= "Stickers" then
								reportStatus(3)
								logger.log("Doing Sticker Stacker")
								goTo(workspace.Toys[label].Platform.Position, label)
								toyUse.time[label] = os.clock()
								gameApi:Event("StickerStackActivate", "Tickets")
							else
								local selectedCount = 0

								if cfg.toys.stackselect then
									for k in pairs(cfg.toys.stackselect) do
										selectedCount += 1
									end
								end

								if selectedCount == 0 then
									controls["Auto Sticker Stacker"].Set(false)
									ui.Notify("Auto Sticker Stacker", "No stickers selected")
									return
								end

								local stickerFile = nil
								local stickerName = nil
								local donatableFiles =
									secureCall(gameApi.StickerStack.GetDonatableStickerFiles, gameApi:Cache())
								if not donatableFiles then
									toyUse.time[label] = os.clock()
									return
								end

								for _, file in ipairs(donatableFiles) do
									local typeName = secureCall(file.GetTypeName, file)

									if typeName then
										if not string.find(typeName, "Star Sign") then
											if not string.find(typeName, "Cub Skin") then
												if cfg.toys.stackselect[typeName] then
													stickerName = typeName
													stickerFile = file
													break
												end
											end
										end
									end
								end

								if not stickerFile then
									toyUse.time[label] = os.clock()
									return
								end
								reportStatus(3)
								logger.log("Doing Sticker Stacker (" .. stickerName .. ")")
								goTo(workspace.Toys[label].Platform.Position, label)
								toyUse.time[label] = os.clock()
								gameApi:Event("StickerStackActivate", stickerFile)
							end

							return
						end
					end
				end

				local function discardStickers()
					local selectedCount = 0

					if cfg.toys.discardselect then
						for k in pairs(cfg.toys.discardselect) do
							selectedCount += 1
						end
					end

					if selectedCount == 0 then
						controls["Auto Delete Stickers"].Set(false)
						ui.Notify("Auto Delete Stickers", "No stickers selected")
						return
					end

					inventory.time.discardstickers = os.clock()
					local Stickers = gameApi:Cache("Stickers")

					for _, sticker in ipairs(Stickers.Book) do
						local stickerName = secureCall(sticker.GetTypeName, sticker)

						if
							not (
								not stickerName
								or not (
									not string.find(stickerName, "Star Sign")
									and not string.find(stickerName, "Cub Skin")
									and cfg.toys.discardselect[stickerName]
								)
							)
						then
							logger.log("Discarding", stickerName)
							gameApi:Event("StickerDiscard", sticker)
							task.wait(0.25)
						end
					end

					for _, sticker in ipairs(Stickers.Inbox) do
						local stickerName = secureCall(sticker.GetTypeName, sticker)

						if
							not (
								not stickerName
								or not (
									not string.find(stickerName, "Star Sign")
									and not string.find(stickerName, "Cub Skin")
									and cfg.toys.discardselect[stickerName]
								)
							)
						then
							logger.log("Discarding", stickerName)
							gameApi:Event("StickerDiscard", sticker)
							task.wait(0.25)
						end
					end
				end

				farmState = {}
				require("@s/farming/sprinklers")(farmState, {
					cfg = function()
						return cfg
					end,
					currentField = function()
						return currentField
					end,
					currentFieldName = function()
						return currentFieldName
					end,
					gameApi = function()
						return gameApi
					end,
					position = function()
						return position
					end,
					threadCount = function()
						return threadCount
					end,
					tracked = function()
						return tracked
					end,
					vector = function()
						return vector
					end,
					setThreadCount = function(value)
						threadCount = value
					end,
					connections = connections,
					disableJumpRequests = disableJumpRequests,
					getFieldAt = getFieldAt,
					getHumanoid = getHumanoid,
					getRootPart = getRootPart,
					localPlayer = localPlayer,
					walkTo = walkTo,
				})

				require("@s/features/quests/overlap")({
					cfg = function()
						return cfg
					end,
					currentField = function()
						return currentField
					end,
					tracked = function()
						return tracked
					end,
					distanceTo = distanceTo,
					getFieldAt = getFieldAt,
					localPlayer = localPlayer,
					questTasks = questTasks,
					threads = threads,
				})

				nextMoveTime = nil
				local touchedMarks = {}

				local buffNames
				tokenPriority, patterns, buffNames = require("@s/farming/data")()

				local pickLob = require("@s/farming/lobs/pick")(function()
					return cfg
				end, function()
					return tracked
				end, function()
					return currentField
				end, getHumanoid, getFieldAt, isPathClear, distanceTo, lobByIcon)

				local pickTargetLegacy = require("@s/farming/pick_target_legacy")({
					cfg = function()
						return cfg
					end,
					tracked = function()
						return tracked
					end,
					state = function()
						return state
					end,
					currentField = function()
						return currentField
					end,
					currentFieldName = function()
						return currentFieldName
					end,
					position = function()
						return position
					end,
					buffs = function()
						return buffs
					end,
					gameApi = function()
						return gameApi
					end,
					secureCall = function()
						return secureCall
					end,
					getFieldAt = getFieldAt,
					isPathClear = isPathClear,
					distanceTo = distanceTo,
					tokenPriority = tokenPriority,
					getRootPart = getRootPart,
					touchedMarks = touchedMarks,
					buffNames = buffNames,
					questTasks = questTasks,
					localPlayer = localPlayer,
					getHumanoid = getHumanoid,
					pickLob = pickLob,
				})

				local farmPriorityMasks = {
					["Combo Coconuts"] = { combococonuts = true, comboamount = true },
					["Showers"] = { showers = true },
					["Precise"] = { precise = true, precise2 = true, precisegroup = true, precisemark = true },
					["Digital Smiley"] = { dupedsmiley = true },
					["Digital Bear Morphs"] = { dupedbear = true },
					["Petals"] = { petals = true },
					["Digital Tokens"] = { dupedtokens = true },
					["Puppy Ball"] = { puppyball = true },
					["Coconuts"] = { coconuts = true },
					["Token Link"] = { tokenlink = true },
					["Priority Tokens"] = { tokens = true },
					["Clouds"] = { clouds = true },
					["Fuzz Bombs"] = { fuzzbombs = true },
					["Bubbles"] = { bubbles = true },
					["Fires"] = { flames = true },
					["Triangulate"] = { triangulate = true },
					["Other Tokens"] = { tokens = true },
					["Leaves"] = { leaves = true },
				}
				local prioritySetting, priorityOrder

				local function selectFarmCategory(opts, name)
					local mask = farmPriorityMasks[name]
					local buckets = {}
					local hasTargets = false

					for key in pairs(mask) do
						if key == "comboamount" or key == "precisegroup" or key == "precisemark" then
							buckets[key] = tracked[key]
						else
							local entries = {}
							for item, value in pairs(tracked[key]) do
								local allowed = true
								if key == "tokens" then
									local cached = item.Name == true
									local icon = cached and item.Icon or item.FrontDecal.Texture
									local priority = cached and item.Rainbow
										or not cached and item:FindFirstChild("Spots")
										or tokenPriority.autofarm[string.match(icon, "%d+")]
									allowed = not not priority == (name == "Priority Tokens")
								end

								if allowed and opts.range then
									local object = item
									if
										key == "precise2"
										or type(item) == "number"
										or key == "flames" and type(value) ~= "number"
									then
										object = value
									elseif key == "clouds" or key == "fuzzbombs" then
										object = item:FindFirstChild("Plane")
									end
									allowed = object and (opts.origin - object.Position).magnitude < opts.range
								end

								if allowed then
									entries[item] = value
									hasTargets = true
								end
							end
							buckets[key] = entries
						end
					end

					if not hasTargets then
						return
					end

					local empty = {}
					local view = setmetatable({}, {
						__index = function(_, key)
							if mask[key] then
								return buckets[key]
							elseif key ~= "comboamount" then
								return empty
							end
						end,
						__newindex = function(self, key, value)
							if mask[key] then
								rawset(self, key, value)
							end
						end,
					})
					local probe = table.clone(opts)
					probe.blooms = false
					if opts.avoid then
						probe.avoid = table.clone(opts.avoid)
					end
					local kind, target = pickTargetLegacy(probe, view)
					return kind, target, probe, rawget(view, "comboamount")
				end

				pickTarget = function(opts)
					local autofarm = cfg.autofarm
					if
						not opts.farmpriorities
						or type(autofarm.farmpriorities) ~= "string"
						or opts.loot
						or opts.avoid
						or opts.rbc
						or opts.nowait
						or opts.range and not opts.origin
						or opts.origin and not opts.range
						or opts.ignorefield
						or opts.petals
						or opts.dupedtokens
						or opts.dupedtokensquest
						or opts.combo
					then
						return pickTargetLegacy(opts)
					end

					if autofarm.autoxflame and not opts.origin and not opts.range then
						for _, child in ipairs(state.passivesgrid:GetChildren()) do
							local background = child:FindFirstChild("BG")
							local icon = background and background:FindFirstChild("Icon")
							if icon and icon.Image == "rbxassetid://2594637519" then
								if icon.ImageTransparency == 0 and tonumber(background.Text.Text) >= 18 then
									return pickTargetLegacy(opts)
								end
								break
							end
						end
					end

					if prioritySetting ~= autofarm.farmpriorities then
						prioritySetting = autofarm.farmpriorities
						priorityOrder = getFarmPriorities()
					end

					local preciseProbe = table.clone(opts)
					preciseProbe.origin = nil
					preciseProbe.range = nil
					local preciseKind, preciseTarget, preciseOptions = selectFarmCategory(preciseProbe, "Precise")
					if preciseOptions and preciseOptions.avoid then
						opts.avoid = preciseOptions.avoid
					end

					local areaLimited = opts.origin and opts.range
					for _, name in ipairs(priorityOrder) do
						if name == "Flowers" then
							return
						elseif name == "Lobs" then
							local lob = pickLob(opts)
							if lob then
								return "Lob", lob
							end
						elseif name == "Blooms" then
							if
								opts.blooms
								and not opts.origin
								and not opts.range
								and (not autofarm.autoscorchingstar or not buffs["Scorching Star Aura"])
							then
								local bestBloom
								for bloom in pairs(tracked.blooms) do
									local stem = bloom:FindFirstChild("Stem")
									if
										stem
										and getFieldAt(stem.Position) == currentField
										and (not opts.avoid or not isPathClear(stem.Position, opts.avoid))
									then
										local distance = distanceTo(stem.Position, true)
										if not bestBloom or distance < bestBloom.distance then
											bestBloom = { position = stem.Position, distance = distance }
										end
									end
								end
								if bestBloom then
									opts.origin = bestBloom.position
									opts.range = 25
									areaLimited = true
								end
							end
						else
							local kind, target, probe, comboamount
							if name == "Precise" and not areaLimited then
								kind, target, probe = preciseKind, preciseTarget, preciseOptions
							else
								kind, target, probe, comboamount = selectFarmCategory(opts, name)
							end

							if
								kind
								and (
									not areaLimited
									or kind == "Triangulate"
									or target and (opts.origin - target.Position).magnitude < opts.range
								)
							then
								if comboamount then
									tracked.comboamount = comboamount
								end
								if probe.avoid then
									opts.avoid = probe.avoid
								end
								return kind, target
							end
						end
					end
				end

				collectObject, collectTarget = require("@s/farming/collector/targets")({
					buffs = function()
						return buffs
					end,
					cfg = function()
						return cfg
					end,
					collectObject = function()
						return collectObject
					end,
					currentField = function()
						return currentField
					end,
					logger = function()
						return logger
					end,
					pickTarget = function()
						return pickTarget
					end,
					position = function()
						return position
					end,
					state = function()
						return state
					end,
					tracked = function()
						return tracked
					end,
					vector = function()
						return vector
					end,
					RunService = RunService,
					distanceTo = distanceTo,
					findPath = findPath,
					getFieldAt = getFieldAt,
					getHumanoid = getHumanoid,
					getRootPart = getRootPart,
					isPathClear = isPathClear,
					touchedMarks = touchedMarks,
				})

				farmStep = function(options)
					if
						not collectTarget(options)
						and not options.ignoreflower
						and (not nextMoveTime or nextMoveTime < os.clock())
					then
						local target = randomFieldPosition(options)

						if
							not target
							or not options.loot
								and not options.skipoverlap
								and not (not cfg.autofarm.farmballoons2 and not cfg.autofarm.farmmarks or questTasks:check(
									target
								))
						then
							nextMoveTime = os.clock() + 0.2
						else
							local distance = distanceTo(target, true)

							if distance > 5 then
								local travelTime = distance / getHumanoid().WalkSpeed
								nextMoveTime = os.clock() + (travelTime > 1 and 1 or travelTime)
								getHumanoid():MoveTo(target)
							else
								nextMoveTime = os.clock() + 0.2
							end
						end
					end
				end

				walkPattern = function()
					local x = vector.X
					local z = vector.Z
					local pattern = patterns[cfg.autofarm.pattern]
					local startCorner = cfg.autofarm.patternstart == "Top Left" and 1
						or cfg.autofarm.patternstart == "Top Right" and 2
						or cfg.autofarm.patternstart == "Bottom Left" and 3
						or cfg.autofarm.patternstart == "Bottom Right" and 4
						or 5
					local target = startCorner == 1

					if target then
						local v138 = position.Z - z / 2 + pattern[4]
						target = Vector3.new(position.X - x / 2 + pattern[3], getRootPart().Position.Y, v138)
					end

					if not target then
						target = startCorner == 2

						if target then
							local v138 = position.Z - z / 2 + pattern[4]
							target = Vector3.new(position.X + x / 2 - pattern[3], getRootPart().Position.Y, v138)
						end
					end

					if not target then
						target = startCorner == 3

						if target then
							local v138 = position.Z + z / 2 - pattern[4]
							target = Vector3.new(position.X - x / 2 + pattern[3], getRootPart().Position.Y, v138)
						end
					end

					if not target then
						target = startCorner == 4

						if target then
							local v138 = position.Z + z / 2 - pattern[4]
							target = Vector3.new(position.X + x / 2 - pattern[3], getRootPart().Position.Y, v138)
						end
					end

					if not target then
						local v138 = position.Z - pattern[2]
						target = Vector3.new(position.X - pattern[1], getRootPart().Position.Y, v138)
					end

					local function applyMoves(moveString)
						local directions = string.match(moveString, "%a+") or ""
						local stepSize = (
							directions == "NW"
							or directions == "NE"
							or directions == "SW"
							or directions == "SE"
						)
								and 5
							or 10
						local stepCount = string.match(moveString, "%d+%.?%d*") or 1

						string.gsub(directions, ".", function(direction)
							if startCorner == 2 then
								target += Vector3.new(
									(direction == "E" and -stepCount or direction == "W" and stepCount or 0) * stepSize,
									0,
									(direction == "N" and -stepCount or direction == "S" and stepCount or 0) * stepSize
								)
							elseif startCorner ~= 3 then
								if startCorner ~= 4 then
									target += Vector3.new(
										(direction == "E" and stepCount or direction == "W" and -stepCount or 0)
											* stepSize,
										0,
										(direction == "N" and -stepCount or direction == "S" and stepCount or 0)
											* stepSize
									)
								else
									target += Vector3.new(
										(direction == "E" and -stepCount or direction == "W" and stepCount or 0)
											* stepSize,
										0,
										(direction == "N" and stepCount or direction == "S" and -stepCount or 0)
											* stepSize
									)
								end
							else
								target += Vector3.new(
									(direction == "E" and stepCount or direction == "W" and -stepCount or 0) * stepSize,
									0,
									(direction == "N" and stepCount or direction == "S" and -stepCount or 0) * stepSize
								)
							end
						end)

						return target
					end

					for i, move in ipairs(pattern) do
						if getHumanoid().Health == 0 then
							error("return", 0)
						elseif i ~= 1 then
							if i > 4 then
								walkTo(applyMoves(move), true, 0)
							end
						else
							walkTo(target, true, 0)
						end
					end
				end

				farmFor = function(options, maxCount, interval)
					local now = os.clock()
					local stepsDone = 0

					while stepsDone <= maxCount do
						if not RunService.Heartbeat:Wait() then
							break
						end

						if not ((interval or 1.2) < os.clock() - now) then
							if getHumanoid().Health == 0 then
								error("return", 0)
							end
						else
							stepsDone += 1
						end

						farmStep(options)
					end
				end

				setFacing = function(enabled)
					if not enabled or threads:Get("face") then
						if
							not enabled
							and not cfg.face.balloons
							and not cfg.face.gballoons
							and not cfg.face.bubbles
							and not cfg.face.gbubbles
							and not cfg.face.blooms
							and not cfg.face.center
							and not cfg.face.fires
						then
							threads:Cancel("face")
							state.stopdig = nil

							if not state.questgyro and state.gyro then
								state.gyro:Destroy()
								state.gyro = nil
							end
						end
					else
						threads:Add("face", function()
							while RunService.Heartbeat:Wait() do
								if not cfg.autofarm.enabled or not (not state.stop and not state.stopface) then
									if not state.questgyro and state.gyro then
										state.gyro:Destroy()
										state.gyro = nil
									else
										state.stopdig = nil
									end
								else
									local faceTarget = nil
									local field = getFieldAt(getRootPart().Position)

									if field then
										if cfg.face.bubbles then
											for k, bubble in pairs(tracked.bubbles) do
												if type(k) == "number" then
													k = bubble
												end

												if distanceTo(k.Position, true) > 6 then
													if getFieldAt(k.Position) == field then
														local distance = distanceTo(k.Position, true)

														if not faceTarget or faceTarget.d < distance then
															faceTarget = { d = distance, v = k }
														end
													end
												end
											end
										end

										if cfg.face.gbubbles then
											for k, bubble in pairs(tracked.bubbles) do
												if type(k) == "number" then
													k = bubble
												end

												if
													not (
														(k.Name ~= true or not k.Gold)
															and (k.Name == true or k.BrickColor.Name ~= "Fire Yellow")
														or not (
															not not (distanceTo(k.Position, true) > 6)
															and getFieldAt(k.Position) == field
														)
													)
												then
													local distance = distanceTo(k.Position, true)

													if not faceTarget or faceTarget.d < distance then
														faceTarget = { d = distance, v = k }
													end
												end
											end
										end

										if not (not cfg.face.balloons or not buffs["Tidal Surge"]) then
											for k in pairs(tracked.balloons) do
												if
													not (
														not k:FindFirstChild("BalloonBody")
														or not k:FindFirstChild("PlayerName")
														or k.PlayerName.Value ~= localPlayer.Name
														or not (
															not not (distanceTo(k.BalloonBody.Position, true) > 6)
															and getFieldAt(k.BalloonBody.Position) == field
														)
													)
												then
													local distance = distanceTo(k.BalloonBody.Position, true)

													if not faceTarget or faceTarget.d < distance then
														faceTarget = { d = distance, v = k.BalloonBody }
													end
												end
											end
										end

										if not (not cfg.face.gballoons or not buffs["Tidal Surge"]) then
											for k in pairs(tracked.balloons) do
												if
													not (
														not k:FindFirstChild("BalloonBody")
														or not k:FindFirstChild("PlayerName")
														or k.PlayerName.Value ~= localPlayer.Name
													)
												then
													if
														not (
															k.BalloonBody.BrickColor.Name ~= "Gold"
															or not (
																not not (distanceTo(k.BalloonBody.Position, true) > 6)
																and getFieldAt(k.BalloonBody.Position) == field
															)
														)
													then
														local distance = distanceTo(k.BalloonBody.Position, true)

														if not faceTarget or faceTarget.d < distance then
															faceTarget = { d = distance, v = k.BalloonBody }
														end
													end
												end
											end
										end

										if cfg.face.blooms then
											for k in pairs(tracked.blooms) do
												local Stem = k:FindFirstChild("Stem")

												if
													not (
														not Stem
														or not (
															not not (distanceTo(Stem.Position, true) > 6)
															and getFieldAt(Stem.Position) == field
														)
													)
												then
													local distance = distanceTo(Stem.Position, true)

													if not faceTarget or faceTarget.d < distance then
														faceTarget = { d = distance, v = Stem }
													end
												end
											end
										end

										if not cfg.face.fires or not cfg.face.refresh then
											if cfg.face.fires then
												for k, flame in pairs(tracked.flames) do
													local flameIsObject = type(flame) ~= "number"

													if flameIsObject then
														k = flame
													end

													if
														(
															not flameIsObject
																and not (not k:FindFirstChild("PF") or not (not not (k.PF.Size.Keypoints[1].Value > 1.4) and k.PF.Color.Keypoints[1].Value.G > 0.2))
															or not (
																not flameIsObject
																or not (not not (k.Size > 1.4) and not k.Dark)
															)
														) and getFieldAt(k.Position) == field
													then
														local distance = distanceTo(k.Position, true)

														if
															distance > 4 and (not faceTarget or distance < faceTarget.d)
														then
															faceTarget = { d = distance, v = k }
														end
													end
												end
											end
										else
											local stopdig = nil

											for k, flame in pairs(tracked.flames) do
												local flameIsObject = type(flame) ~= "number"

												if flameIsObject then
													k = flame
												end

												if
													not (
														not flameIsObject
														and not (
															not k:FindFirstChild("PF")
															or not (
																not not (k.PF.Size.Keypoints[1].Value > 1.4)
																and k.PF.Color.Keypoints[1].Value.G > 0.2
															)
														)
													)
												then
													if not flameIsObject then
														continue
													end

													if not (not not (k.Size > 1.4) and not k.Dark) then
														continue
													end
												end

												if getFieldAt(k.Position) == field then
													local distance = distanceTo(k.Position, true)

													if
														not (
															(
																not flameIsObject
																or not (not not (k.T > 3) and distance < 30)
															)
															and not (
																not flameIsObject
																and not (
																	not (os.clock() - flame < 3) or not (distance < 30)
																)
															)
														)
													then
														stopdig = true
													end

													if
														(
																not flameIsObject
																or not (k.T < 3)
																or not (not not (distance > 4) and distance < 30)
															)
															and not (not flameIsObject and not not (os.clock() - flame > 3) and not not (distance > 4) and distance < 30)
														or not (
															not faceTarget
															or not faceTarget.flame
															or distance < faceTarget.d
														)
													then
														if
															distance > 4
															and (
																not faceTarget
																or not faceTarget.flame and distance < faceTarget.d
															)
														then
															faceTarget = { d = distance, v = k }
														end
													else
														faceTarget = { flame = true, d = distance, v = k }
													end
												end
											end

											if not faceTarget or not faceTarget.flame then
												state.stopdig = stopdig
											else
												state.stopdig = nil
											end
										end

										if
											not faceTarget
											and not (not cfg.face.center or not (distanceTo(position, true) > 6))
										then
											faceTarget = { v = field }
										end
									end

									if cfg.face.method ~= "BodyGyro" then
										if faceTarget then
											if
												UserInputService.MouseIcon
												~= "rbxasset://textures/MouseLockedCursor.png"
											then
												input.prepareInput()
												input.pressKey(Enum.KeyCode.LeftShift)
											end

											local position2 = faceTarget.v.Position
											local currentCamera = workspace.CurrentCamera
											currentCamera.CFrame = CFrame.lookAt(
												currentCamera.CFrame.Position,
												Vector3.new(
													position2.X,
													currentCamera.CFrame.Position.Y - 30,
													position2.Z
												)
											)
										end
									else
										local rootPart = getRootPart()
										local gyro = state.gyro

										if not gyro then
											gyro = Instance.new("BodyGyro")
											state.gyro = gyro
											gyro.D = 0
											gyro.P = 5000
											gyro.Parent = rootPart
										end

										if not faceTarget then
											gyro.MaxTorque = Vector3.new(0, 0, 0)
										else
											gyro.MaxTorque = Vector3.new(0, math.huge, 0)
											gyro.CFrame = CFrame.new(rootPart.Position, faceTarget.v.Position)
										end
									end
								end
							end
						end)
					end
				end

				equipAccessory = function(label, skipRespawn)
					local isOwned = nil

					for _, ownedItem in ipairs(gameApi:Cache("Accessories")) do
						if ownedItem == label then
							isOwned = true
							break
						end
					end

					if not isOwned then
						controls["Auto Honey Mask"].Set(false)
						controls["Auto RBC Mask"].Set(false)

						if label == "Demon Mask" then
							controls["Auto Demon Mask"].Set(false)
						end

						logger.warn(label, "is not owned")
						return
					end

					reportStatus(3)
					logger.log("Getting", label)
					local succeeded = false

					for i = 1, 4 do
						succeeded = succeeded
							or pcall(function()
								if label == "Bubble Mask" then
									goTo(locations.BlueHQ, tool)
								elseif label == "Diamond Mask" then
									goTo(locations.DiamondMaskShop, label)
								elseif label == "Fire Mask" then
									goTo(locations.RedHQ, label)
								elseif label == "Demon Mask" then
									goTo(locations.LavaShop, label)
								elseif label ~= "Honey Mask" then
									if label == "Gummy Mask" then
										handlers["Glue Dispenser"](locations.GummyBearShop)
									end
								else
									goTo(locations.Ace, label)
								end
							end)
					end

					if not succeeded then
						task.wait(1)
						error("return", 0)
					end

					task.wait(0.25)
					gameApi:Event("ItemPackageEvent", "Equip", { Type = label, Category = "Accessory" })

					if not skipRespawn and label == "Gummy Mask" then
						getHumanoid().Health = 0
						localPlayer.CharacterAdded:Wait()
						task.wait(1)
					end
				end

				equipCollector = function(label, skipRespawn)
					local isOwned = nil

					for _, ownedItem in ipairs(gameApi:Cache("Collectors")) do
						if ownedItem == label then
							isOwned = true
							break
						end
					end

					if not isOwned then
						logger.warn(label, "is not owned")
						controls["Auto RBC Tool"].Set(false)
						return
					end

					reportStatus(3)
					logger.log("Getting", label)
					local succeeded = false

					for i = 1, 4 do
						succeeded = succeeded
							or pcall(function()
								if label == "Tide Popper" then
									goTo(locations.BlueHQ, label)
								elseif label == "Dark Scythe" then
									goTo(locations.RedHQ, label)
								elseif label ~= "Petal Wand" then
									if label == "Gummyballer" then
										handlers["Glue Dispenser"](locations.GummyBearShop)
									end
								else
									goTo(locations["Petal Shop"], label)
								end
							end)
					end

					if not succeeded then
						task.wait(1)
						error("return", 0)
					end

					task.wait(0.25)
					gameApi:Event("ItemPackageEvent", "Equip", { Type = label, Category = "Collector" })

					if not skipRespawn and label == "Gummyballer" then
						getHumanoid().Health = 0
						localPlayer.CharacterAdded:Wait()
						task.wait(1)
					end
				end

				getAggroMobs = function()
					local aggroPositions = {}

					for k in pairs(tracked.mobs) do
						local Target = k:FindFirstChild("Target")
						local name = k.Name
						if
							not Target
							or not Target.Value
							or Target.Value.Name ~= localPlayer.Name
							or not string.find(name, "Ladybug")
								and not string.find(name, "Rhino")
								and not string.find(name, "Spider")
								and not string.find(name, "Mantis")
								and not string.find(name, "Scorpion")
								and not string.find(name, "Werewolf")
						then
							continue
						end
						local now = os.clock()
						local HumanoidRootPart = k:FindFirstChild("HumanoidRootPart")

						while not HumanoidRootPart and not (not k.Parent or not (os.clock() - now < 1)) do
							HumanoidRootPart = k:FindFirstChild("HumanoidRootPart")
							RunService.Heartbeat:Wait()
						end

						if not HumanoidRootPart or not k.Parent then
							continue
						end
						local field = getFieldAt(HumanoidRootPart.Position)
						local now2, pineSide = os.clock()
						if not field or field ~= getFieldAt(getRootPart().Position) then
							continue
						end
						walkTo(position, true, 8)
						aggroPositions[k] = HumanoidRootPart.Position

						while not (not k.Parent or not (os.clock() - now2 < 30)) do
							if not RunService.Heartbeat:Wait() then
								break
							end

							if getFieldAt(getRootPart().Position) ~= field then
								return
							end

							if field.Name == "Pine Tree Forest" then
								if not pineSide or pineSide == "left" then
									walkTo(position - Vector3.new(0, 0, 15), true, 8)
									pineSide = "right"
								else
									walkTo(position + Vector3.new(0, 0, 15), true, 8)
									pineSide = "left"
								end
							end

							task.wait(0.5)
							disableJumpRequests()
							task.wait(1)
							aggroPositions[k] = HumanoidRootPart.Position
						end
					end

					for _, mobPosition in pairs(aggroPositions) do
						local stats = discord.stats
						stats["Total Bug Kills"] = stats["Total Bug Kills"] + 1
						farmFor({ ignoreprio = true, loot2 = true, loot = true, origin = mobPosition, range = 25 }, 9)
					end
				end

				findPlanter = function(planterName)
					for _, planter in ipairs(tracked.planters) do
						if planter.name ~= planterName then
							continue
						end
						return planter
					end
				end

				local function harvestPlanter(planterData)
					reportStatus(3)
					logger.log("Harvesting", planterData.name, "in", planterData.field)
					setField(planterData.field)
					goToField()
					walkTo(planterData.position, true, 5)
					local planterTypes, actorID = secureCall(require(ReplicatedStorage.PlanterTypes).GetTypes)

					for _, localPlanter in pairs(debug.getupvalue(gameApi.LocalPlanters, 1)) do
						if localPlanter.IsMine then
							if planterTypes[localPlanter.Type].DisplayName == planterData.name then
								actorID = localPlanter.ActorID
								break
							end
						end
					end

					if not actorID then
						logger.warn("Failed to find planter ID for", planterData.name)
						error("return", 0)
					end

					for i = 1, 2 do
						if findPlanter(planterData.name) then
							input:pressActivateButton()
							gameApi:Event("PlanterModelCollect", actorID)
							local now = os.clock()

							while not (not findPlanter(planterData.name) or not (os.clock() - now < 2)) do
								RunService.Heartbeat:Wait()
							end
						end
					end

					if findPlanter(planterData.name) then
						logger.warn("Failed to harvest", planterData.name)
						error("return", 0)
					end

					local stats = discord.stats
					stats["Total Planters"] = stats["Total Planters"] + 1
					farmFor({ loot = true }, planterData.name == "The Planter Of Plenty" and 50 or 40, 4)
				end

				local function plantMonthly(planterName, fieldName, suffix)
					local ok = not inventory.time[planterName]

					if not ok then
						local plantedTime = inventory.time[planterName]
						ok = not not (os.clock() - plantedTime > 30)
					end

					if ok then
						reportStatus(3)
						logger.log("Planting", planterName, "in", fieldName, suffix and "(" .. suffix .. ")" or "")
						setField(fieldName)
						goToField()
						walkTo(position, true)

						if inventory:Use(planterName) then
							local now = os.clock()

							while not findPlanter(planterName) and os.clock() - now < 2 do
								RunService.Heartbeat:Wait()
							end

							return true
						end
					end
				end

				local function pickPlanterField(candidateFields, planterName)
					local bestGrowth = 0
					local bestPlanter = nil
					local bestField = nil
					local allowedplanters = cfg.autoquest.allowedplanters

					if not (not candidateFields or not planterName or not inventory.planters[planterName]) then
						for _, candidateField in ipairs(candidateFields) do
							if availableFields[candidateField] then
								local growth = planterInfo.planters[planterName].GrowthFields[candidateField] or 0

								if bestGrowth < growth then
									local occupied = nil

									for _, planter in ipairs(tracked.planters) do
										if planter.field == candidateField then
											occupied = true
											break
										end
									end

									if not occupied then
										bestGrowth = growth
										bestPlanter = planterName
										bestField = candidateField
									end
								end
							end
						end
					elseif not planterName or not inventory.planters[planterName] then
						if not candidateFields then
							for k in pairs(availableFields) do
								local occupied = nil

								for _, planter in ipairs(tracked.planters) do
									if planter.field == k then
										occupied = true
										break
									end
								end

								if not occupied then
									for k2, planter in pairs(planterInfo.planters) do
										if
											not (
												not allowedplanters[k2]
												or not (not findPlanter(k2) and inventory.planters[k2])
											)
										then
											local growth = planter.GrowthFields[k] or 0

											if bestGrowth < growth then
												bestGrowth = growth
												bestPlanter = k2
												bestField = k
											end
										end
									end
								end
							end
						else
							for _, candidateField in ipairs(candidateFields) do
								if availableFields[candidateField] then
									local occupied = nil

									for _, planter in ipairs(tracked.planters) do
										if planter.field == candidateField then
											occupied = true
											break
										end
									end

									if not occupied then
										for k, planter in pairs(planterInfo.planters) do
											if
												not (
													not allowedplanters[k]
													or not (not findPlanter(k) and inventory.planters[k])
												)
											then
												local growth = planter.GrowthFields[candidateField] or 0

												if bestGrowth < growth then
													bestGrowth = growth
													bestPlanter = k
													bestField = candidateField
												end
											end
										end
									end
								end
							end
						end
					else
						for k in pairs(availableFields) do
							local growth = planterInfo.planters[planterName].GrowthFields[k] or 0

							if bestGrowth < growth then
								local occupied = nil

								for _, planter in ipairs(tracked.planters) do
									if planter.field == k then
										occupied = true
										break
									end
								end

								if not occupied then
									bestGrowth = growth
									bestPlanter = planterName
									bestField = k
								end
							end
						end
					end

					return bestPlanter, bestField
				end

				planterRewards = require("@s/features/planters/rewards")({
					cfg = function()
						return cfg
					end,
					tracked = function()
						return tracked
					end,
					inventory = function()
						return inventory
					end,
					buffs = function()
						return buffs
					end,
					gameApi = function()
						return gameApi
					end,
					secureCall = function()
						return secureCall
					end,
					ui = function()
						return ui
					end,
					HttpService = HttpService,
					availableFields = availableFields,
					controls = controls,
					findMatch = findMatch,
					findPlanter = findPlanter,
					harvestPlanter = harvestPlanter,
					isPlanterItemConflict = isPlanterItemConflict,
					localPlayer = localPlayer,
					pickPlanterField = pickPlanterField,
					plantMonthly = plantMonthly,
					planterInfo = planterInfo,
					saveConfig = saveConfig,
				})

				useItems = require("@s/features/materials/use_items")({
					buffs = function()
						return buffs
					end,
					cache = function()
						return cache
					end,
					cfg = function()
						return cfg
					end,
					inventory = function()
						return inventory
					end,
					logger = function()
						return logger
					end,
					state = function()
						return state
					end,
					saveConfig = saveConfig,
				})

				doAntChallenge = require("@s/features/combat/ant_challenge")({
					buffs = function()
						return buffs
					end,
					cfg = function()
						return cfg
					end,
					gameApi = function()
						return gameApi
					end,
					inventory = function()
						return inventory
					end,
					logger = function()
						return logger
					end,
					nextMoveTime = function()
						return nextMoveTime
					end,
					position = function()
						return position
					end,
					secureCall = function()
						return secureCall
					end,
					state = function()
						return state
					end,
					toyUse = function()
						return toyUse
					end,
					tracked = function()
						return tracked
					end,
					setNextMoveTime = function(value)
						nextMoveTime = value
					end,
					RunService = RunService,
					collectTarget = collectTarget,
					connections = connections,
					distanceTo = distanceTo,
					equipAccessory = equipAccessory,
					farmState = farmState,
					getFieldAt = getFieldAt,
					getHumanoid = getHumanoid,
					getRootPart = getRootPart,
					getTimer = getTimer,
					goTo = goTo,
					localPlayer = localPlayer,
					randomFieldPosition = randomFieldPosition,
					reportStatus = reportStatus,
					setField = setField,
					threads = threads,
					useItems = useItems,
				})

				windShrine = function(forcedItem, forcedAmount)
					if not getTimer("Wind Shrine") then
						local lastDonation = gameApi:Cache({ "SystemTimes", "WindShrine" })
						if not (not lastDonation or not (workspace:GetServerTimeNow() - lastDonation < 3600)) then
							setTimer("Wind Shrine", os.time() + (3600 - (workspace:GetServerTimeNow() - lastDonation)))
							return
						end
					end

					local ok = not getTimer("Wind Shrine")

					if not ok then
						local now = os.time()
						ok = getTimer("Wind Shrine") < now
					end

					if ok then
						local donateItem = forcedItem
						local shrineamount = forcedAmount
						local eggType = nil

						if not donateItem and cfg.combat.donatevials then
							shrineamount = inventory:Get("Cloud Vial")

							if not (not shrineamount or not (shrineamount >= 3)) then
								donateItem = "Cloud Vial"
							end
						end

						if not donateItem and cfg.toys.windshrine then
							shrineamount = inventory:Get(cfg.toys.shrineitem)

							if shrineamount then
								donateItem = cfg.toys.shrineitem
								shrineamount = cfg.toys.shrineamount
							end
						end

						if not donateItem then
							return
						end

						if not inventory.names then
							local eggTypes = secureCall(gameApi.EggTypes)
							inventory.names = {}

							for k, eggInfo in pairs(eggTypes) do
								inventory.names[k] = eggInfo.DisplayName

								if eggInfo.DisplayName == donateItem then
									eggType = k
								end
							end
						else
							for k, name in pairs(inventory.names) do
								if name == donateItem then
									eggType = k
									break
								end
							end
						end

						if not eggType then
							logger.warn("Failed to find egg type for", donateItem)
							setTimer("Wind Shrine", os.time() + 60)
							return
						end

						local position2 = workspace.NPCs["Wind Shrine"].Platform.Position
						reportStatus(3)
						logger.log("Donating x" .. shrineamount, donateItem)
						goTo(position2 + Vector3.new(0, 10, 0), "Wind Shrine")
						setTimer("Wind Shrine", os.time() + 3600)
						gameApi:Event("WindShrineDonation", eggType, shrineamount)
						task.wait(0.5)
						gameApi:Event("WindShrineTrigger")
						task.wait(0.5)

						farmFor({
							ignoreflower = true,
							ignorefield = true,
							ignoreprio = true,
							origin = position2,
							range = 50,
							loot2 = true,
							loot = true,
						}, 20)
					end
				end

				useBlender = function(recipe, count, speedUp, logPrefix, checkOnly)
					local playerCache = gameApi:Cache()
					local blenderState = playerCache.BlenderState

					if blenderState then
						local recipeInfo = secureCall(gameApi.Blender, blenderState.Recipe)
						local floor = math.floor
						local clamp = math.clamp
						local baseElapsed = playerCache.PlaytimeAtLoad + (playerCache.OfflineProgressTime or 0)
						local loadTime = playerCache.LoadTime
						local startTime = blenderState.StartTime

						if
							not (
								blenderState.Count
								<= floor(
									clamp(
										(baseElapsed + (workspace:GetServerTimeNow() - loadTime) - startTime)
											/ (blenderState.Count * recipeInfo.Time),
										0,
										1
									) * blenderState.Count
								)
							)
						then
							local totalTime = blenderState.Count * recipeInfo.Time
							local baseElapsed2 = playerCache.PlaytimeAtLoad + (playerCache.OfflineProgressTime or 0)
							local loadTime2 = playerCache.LoadTime
							local startTime2 = blenderState.StartTime
							local remainingTime = totalTime
								- (baseElapsed2 + (workspace:GetServerTimeNow() - loadTime2) - startTime2)
							setTimer("Blender", os.time() + remainingTime)
							return
						end

						logger.log("Claiming x" .. blenderState.Count, blenderState.Recipe, "from Blender")
						goTo(workspace.Toys.Blender.Platform.Position, "Blender")
						gameApi:Event("BlenderCommand", "StopOrder")
						gameApi:CacheSet("BlenderState", nil)
						task.wait(1)
						error("return", 0)
					end

					if checkOnly then
						return
					end
					local recipeInfo = secureCall(gameApi.Blender, recipe)
					local requiredIngredients = {}
					local missingIngredients = {}

					for _, ingredient in ipairs(recipeInfo.Ingredients) do
						table.insert(requiredIngredients, {
							Category = ingredient.Category,
							Type = ingredient.Type,
							Amount = ingredient.Amount * count,
						})
					end

					for _, requiredIngredient in ipairs(requiredIngredients) do
						if not secureCall(gameApi.ItemPackages.PlayerHas, requiredIngredient, playerCache) then
							table.insert(missingIngredients, requiredIngredient)
						end
					end

					for _, missingIngredient in ipairs(missingIngredients) do
						local missingAmount = missingIngredient.Amount - (playerCache.Eggs[missingIngredient.Type] or 0)

						if cfg.toys.progblender then
							logger.log(logPrefix, "Crafting x" .. count, recipe)
							logger.log(logPrefix, "Missing x" .. missingAmount, missingIngredient.Type)
						end

						if locations.blender[missingIngredient.Type] then
							useBlender(missingIngredient.Type, missingAmount, speedUp, logPrefix)
						end

						setTimer("Blender", os.time() + 15)
						return
					end

					logger.log(logPrefix, "Crafting x" .. count, recipe)
					goTo(workspace.Toys.Blender.Platform.Position, "Blender")
					local BlenderCommand =
						gameApi:Event("BlenderCommand", "PlaceOrder", { Recipe = recipe, Count = count })

					if BlenderCommand then
						local craftTime = recipeInfo.Time * count
						setTimer("Blender", os.time() + craftTime)
						gameApi:CacheSet("BlenderState", BlenderCommand)

						if
							not (
								not speedUp or not inventory:Has({ Ticket = count / recipeInfo.AutoCompletePerTicket })
							)
						then
							gameApi:Event("BlenderCommand", "SpeedUpOrder")
						end
					end
				end

				local function nectarCondenser(label)
					local selectedCount = 0

					if cfg.toys.nectars then
						for k in pairs(cfg.toys.nectars) do
							selectedCount += 1
						end
					end

					if selectedCount ~= 0 then
						if
							not inventory.time.condenser
							or inventory.time.condenser == 0
							or inventory.time.condenser + 60 < os.clock()
						then
							inventory.time.condenser = os.clock()

							for k, nectarBuff in pairs(buffs.Nectar) do
								if
									nectarBuff.Size.Y.Scale > 0.5
									and not (
										not cfg.toys.nectars[k] or not inventory:Has({ [k .. " Vial"] = "lessthan10" })
									)
								then
									logger.log("Condensing", k, "Nectar")
									goTo(workspace.Toys[label].Platform.Position, label)

									if not input:pressActivateButton() then
										logger.warn("Failed to activate", label)
										inventory.time[k .. " Viallessthan10"] = os.clock()
										continue
									end

									local activateButton = gameGui.ActivateButton
									local now = os.clock()

									while
										activateButton.BackgroundColor3 ~= Color3.fromRGB(50, 131, 255)
										and os.clock() - now < 8
									do
										RunService.Heartbeat:Wait()
									end

									if activateButton.BackgroundColor3 ~= Color3.fromRGB(50, 131, 255) then
										inventory.time[k .. " Viallessthan10"] = os.clock()
										return
									end
									gameApi:Event("NectarCondenser", k)
									task.wait(0.5)
								end
							end
						end
					else
						controls["Auto Condenser"].Set(false)
						ui.Notify("Auto Nectar Condenser", "You must select at least one nectar")
					end
				end

				toyUse.messages = {
					["discover 3 mythic bee types"] = "Auto Meteor Shower",
					["discover 4 legendary bee types"] = "Auto Honeystorm",
					["discover 5 bee types"] = "Auto Wealth Clock",
					["discover 8 legendary bee types"] = "Auto Sprout Summoner",
					["an empty plate"] = "Auto Beesmas Feast",
					["the red bees are having trouble lighting the candles"] = "Auto Candles",
					["this gingerbread house is far from complete"] = "Auto Gingerbread House",
					["this art is missing something"] = "Auto Onett's Lid Art",
					["this strange thing is looking a little rusty"] = "Auto Samovar",
					["this mantle looks so barren without stockings on the hooks"] = "Auto Stockings",
					["the snow machine is missing some integral parts"] = "Auto Snow Machine",
					["this satellite dish isn't working"] = "Auto Gummy Beacon",
					["have 1 gifted bee"] = "Auto Royal Jelly Dispenser",
					["looks like you need a membership of some sort to play winter memory match"] = "Auto Winter Memory Match",
					["you need 100 snowflakes"] = "Auto Winter Memory Match",
					["is this unsightly scaffolding"] = "Auto Robo Party",
					["last year's snowbear is already complete"] = "Auto Snowbear",
					["earn 2 goo badges to use the glue dispenser"] = "Auto Glue Dispenser",
				}

				local toyContext = {
					buffs = function()
						return buffs
					end,
					cfg = function()
						return cfg
					end,
					equipAccessory = function()
						return equipAccessory
					end,
					farmFor = function()
						return farmFor
					end,
					farmStep = function()
						return farmStep
					end,
					gameApi = function()
						return gameApi
					end,
					goTo = function()
						return goTo
					end,
					goToField = function()
						return goToField
					end,
					handlers = function()
						return handlers
					end,
					inventory = function()
						return inventory
					end,
					logger = function()
						return logger
					end,
					memoryMatch = function()
						return memoryMatch
					end,
					monsterSpawners = function()
						return monsterSpawners
					end,
					pickTarget = function()
						return pickTarget
					end,
					reportStatus = function()
						return reportStatus
					end,
					secureCall = function()
						return secureCall
					end,
					setField = function()
						return setField
					end,
					state = function()
						return state
					end,
					tokenPriority = function()
						return tokenPriority
					end,
					toyUse = function()
						return toyUse
					end,
					tracked = function()
						return tracked
					end,
					useToyTimed = function()
						return useToyTimed
					end,
					windShrine = function()
						return windShrine
					end,
					Lighting = Lighting,
					RunService = RunService,
					controls = controls,
					discardStickers = discardStickers,
					distanceTo = distanceTo,
					findMatch = findMatch,
					gameGui = gameGui,
					getHumanoid = getHumanoid,
					getTimer = getTimer,
					input = input,
					localPlayer = localPlayer,
					mobCooldown = mobCooldown,
					nectarCondenser = nectarCondenser,
					setTimer = setTimer,
					stickerPrinter = stickerPrinter,
				}

				require("@s/features/toys/use_toy")(toyContext)
				useDispensers = require("@s/features/toys/dispensers")(toyContext)
			end

			do
				local function instantConvert()
					if cfg.convert.instantType["Honey Wreath"] then
						if
							not gameApi:IsRbcRoundRunning()
							and not (
								not toyUse:Do("Honey Wreath", true)
								or not (
									not cfg.convert.convertField
									or not (
										(not currentField or getFieldAt(getRootPart().Position) ~= currentField)
										and not (distanceTo(workspace.Toys["Honey Wreath"].Platform.Position) < 20)
									)
								)
							)
						then
							local v123 = toyUse:Do("Honey Wreath")

							if v123 ~= "error" then
								if v123 then
									return true
								end
							else
								cfg.convert.instantType["Honey Wreath"] = nil
								controls["Instant Convert Type"].Set(cfg.convert.instantType)
							end
						end
					end

					if
						not cfg.convert.instantType["Micro Converter"]
						or not currentField
						or getFieldAt(getRootPart().Position) ~= currentField
						or not inventory:Use("Micro-Converter", true)
					then
						if
							not cfg.convert.instantType["Ticket Converters"]
							or not inventory:Has({ Ticket = 1 })
							or (
									not toyUse:Do("Instant Converter", true)
									or not (
										(
											not cfg.convert.convertField
											or not (
												(not currentField or getFieldAt(getRootPart().Position) ~= currentField)
												and not (
													distanceTo(workspace.Toys["Instant Converter"].Platform.Position)
													< 20
												)
											)
										) and toyUse:Do("Instant Converter")
									)
								)
								and not (not not (state.bees >= 10) and not (not toyUse:Do("Instant Converter B", true) or not ((not cfg.convert.convertField or not ((not currentField or getFieldAt(
									getRootPart().Position
								) ~= currentField) and not (distanceTo(
									workspace.Toys["Instant Converter B"].Platform.Position
								) < 20))) and toyUse:Do("Instant Converter B"))) or not not (state.bees >= 25) and not (not toyUse:Do(
									"Instant Converter C",
									true
								) or not ((not cfg.convert.convertField or not ((not currentField or getFieldAt(
									getRootPart().Position
								) ~= currentField) and not (distanceTo(
									workspace.Toys["Instant Converter C"].Platform.Position
								) < 20))) and toyUse:Do("Instant Converter C"))))
						then
							return
						end
						return true
					end

					cache.Materials.microconverter = os.time()
					return true
				end

				bagPercent = function()
					local bagFillPercent = localPlayer.CoreStats.Pollen.Value
						/ localPlayer.CoreStats.Capacity.Value
						* 100

					if cfg.convert.waitBeforeConverting then
						if not state.lastfullbag and cfg.convert.convertHoneyAt <= bagFillPercent then
							state.lastfullbag = os.clock()
						elseif bagFillPercent < cfg.convert.convertHoneyAt then
							state.lastfullbag = nil
						end
					end

					return bagFillPercent
				end

				local function getHiveBalloon()
					for _, child in ipairs(workspace.Balloons.HiveBalloons:GetChildren()) do
						local BalloonRoot = child:FindFirstChild("BalloonRoot")
						if not BalloonRoot then
							continue
						end

						if BalloonRoot.Position.X ~= localPlayer.SpawnPos.Value.Position.X then
							continue
						end
						return true
					end
				end

				shouldConvert, convertHoney = require("@s/features/conversion")({
					cfg = function()
						return cfg
					end,
					cache = function()
						return cache
					end,
					buffs = function()
						return buffs
					end,
					currentField = function()
						return currentField
					end,
					inventory = function()
						return inventory
					end,
					state = function()
						return state
					end,
					logger = function()
						return logger
					end,
					tracked = function()
						return tracked
					end,
					secureCall = function()
						return secureCall
					end,
					gameApi = function()
						return gameApi
					end,
					localPlayer = localPlayer,
					distanceTo = distanceTo,
					getHumanoid = getHumanoid,
					equipAccessory = equipAccessory,
					getFieldAt = getFieldAt,
					getRootPart = getRootPart,
					getHiveBalloon = getHiveBalloon,
					locations = locations,
					instantConvert = instantConvert,
					bagPercent = bagPercent,
					input = input,
					reportStatus = reportStatus,
					RunService = RunService,
					closePopups = closePopups,
					pickBoostedField = pickBoostedField,
					goTo = goTo,
					useItems = useItems,
					farmFor = farmFor,
				})
			end

			local function findFirefly(recentlySeen)
				local closestFirefly = nil

				for k in pairs(tracked.fireflies) do
					local seenClock = recentlySeen and recentlySeen[k]

					if not seenClock or os.clock() - seenClock > 2 then
						local BodyVelocity = k:FindFirstChild("BodyVelocity")

						if not (not BodyVelocity or BodyVelocity.Velocity ~= Vector3.new(0, 0, 0)) then
							local distance = distanceTo(k.Position)

							if not closestFirefly or distance < closestFirefly.d then
								closestFirefly = { d = distance, v = k }
							end
						end
					end
				end

				return closestFirefly and closestFirefly.v
			end

			nightMemoryMatch = function()
				if
					not (
						not cfg.toys.enabled
						or not cfg.memorymatch.night
						or not (not not (state.bees >= 30) and not not (localPlayer.CoreStats.Honey.Value > 5000000))
					)
				then
					local ok = not getTimer("Night Memory Match")

					if not ok then
						local now = os.time()
						ok = getTimer("Night Memory Match") < now
					end

					if not (not ok or not (cfg.vars.movement == "Tween" or getHumanoid().WalkSpeed < 50)) then
						return
					end
				end

				local firefly = findFirefly()

				if firefly then
					local field2 = getFieldAt(firefly.Position)

					if not (not field2 or not availableFields[field2.Name]) then
						local now = os.clock()
						local seenFireflies = {}
						reportStatus(3)
						logger.log("Fireflies: Found in", field2.Name)
						setField(field2.Name)

						while
							not (
								not cfg.autofarm.farmfireflies
								or not (
									(Lighting.ClockTime >= 19 or not not (Lighting.ClockTime <= 5))
									and os.clock() - now < 120
								)
							)
						do
							if not RunService.Heartbeat:Wait() then
								break
							end

							local ok, result = pcall(function()
								if
									not cfg.convert.convertHoney and not cfg.convert.convertHiveBalloon
									or not shouldConvert(true)
								then
									local v126 = nil

									if firefly then
										local field = getFieldAt(firefly.Position)

										if not (not field or not availableFields[field.Name]) then
											if field2.Name ~= field.Name then
												logger.log("Fireflies: Found in", field.Name)
											end

											field2 = field
											setField(field.Name)
											goToField()

											if cfg.combat.avoidmobs then
												getAggroMobs()
											end

											walkTo(firefly.Position, true, 5)
											now = os.clock()
											seenFireflies[firefly] = now
											firefly = findFirefly(seenFireflies)
											v126 = true
										end
									end

									if not v126 then
										goToField()

										if cfg.combat.avoidmobs then
											getAggroMobs()
										end

										farmStep({ loot = true })
										firefly = findFirefly(seenFireflies)
									end
								elseif shouldConvert() then
									convertHoney()
								end
							end)

							if
								not ok
								and not (result == "return" or string.find(result, "invalid key to 'next'", 1, true))
							then
								task.wait()
								logger.warn(result)
								task.wait(1)
							end
						end
					end
				end
			end
		end

		local findPuffshroom, farmPuffshroom = require("@s/features/puffshrooms")({
			cfg = function()
				return cfg
			end,
			tracked = function()
				return tracked
			end,
			buffs = function()
				return buffs
			end,
			logger = function()
				return logger
			end,
			monsterSpawners = function()
				return monsterSpawners
			end,
			RunService = RunService,
			availableFields = availableFields,
			distanceTo = distanceTo,
			getFieldAt = getFieldAt,
			getRootPart = getRootPart,
			mobCooldown = mobCooldown,
			shouldConvert = shouldConvert,
			setField = setField,
			localPlayer = localPlayer,
			equipAccessory = equipAccessory,
			goTo = goTo,
			walkTo = walkTo,
			farmState = farmState,
			getAggroMobs = getAggroMobs,
			input = input,
			reportStatus = reportStatus,
			farmStep = farmStep,
			convertHoney = convertHoney,
			farmFor = farmFor,
		})

		local destroyTotems = require("@s/features/stickbug_totems")({
			cfg = function()
				return cfg
			end,
			tracked = function()
				return tracked
			end,
			RunService = RunService,
			availableFields = availableFields,
			getFieldAt = getFieldAt,
			getHumanoid = getHumanoid,
			setField = setField,
			shouldConvert = shouldConvert,
			goToField = goToField,
			getAggroMobs = getAggroMobs,
			farmState = farmState,
			input = input,
			farmStep = farmStep,
			handleMondoChick = function(...)
				return handleMondoChick(...)
			end,
			convertHoney = convertHoney,
		})

		local autofarmLoop

		do
			local findSprout, farmSprouts = require("@s/features/sprouts")({
				cfg = function()
					return cfg
				end,
				inventory = function()
					return inventory
				end,
				logger = function()
					return logger
				end,
				monsterSpawners = function()
					return monsterSpawners
				end,
				tracked = function()
					return tracked
				end,
				Lighting = Lighting,
				RunService = RunService,
				availableFields = availableFields,
				controls = controls,
				convertHoney = convertHoney,
				discord = discord,
				farmState = farmState,
				farmStep = farmStep,
				getAggroMobs = getAggroMobs,
				getFieldAt = getFieldAt,
				getRootPart = getRootPart,
				goToField = goToField,
				mobCooldown = mobCooldown,
				reportStatus = reportStatus,
				saveConfig = saveConfig,
				setField = setField,
				shouldConvert = shouldConvert,
			})

			local killCommando

			killCommando = require("@s/features/combat/commando")({
				cfg = function()
					return cfg
				end,
				logger = function()
					return logger
				end,
				monsterSpawners = function()
					return monsterSpawners
				end,
				position = function()
					return position
				end,
				state = function()
					return state
				end,
				toyUse = function()
					return toyUse
				end,
				tracked = function()
					return tracked
				end,
				vector = function()
					return vector
				end,
				setCurrentFieldName = function(value)
					currentFieldName = value
				end,
				setPosition = function(value)
					position = value
				end,
				setVector = function(value)
					vector = value
				end,
				RunService = RunService,
				discord = discord,
				distanceTo = distanceTo,
				equipAccessory = equipAccessory,
				farmStep = farmStep,
				getHumanoid = getHumanoid,
				getRootPart = getRootPart,
				goTo = goTo,
				localPlayer = localPlayer,
				mobCooldown = mobCooldown,
				reportStatus = reportStatus,
				useItems = useItems,
			})

			local killMondo = require("@s/features/combat/mondo")({
				cfg = function()
					return cfg
				end,
				currentField = function()
					return currentField
				end,
				logger = function()
					return logger
				end,
				position = function()
					return position
				end,
				tracked = function()
					return tracked
				end,
				vector = function()
					return vector
				end,
				RunService = RunService,
				discord = discord,
				equipAccessory = equipAccessory,
				farmState = farmState,
				farmStep = farmStep,
				getFieldAt = getFieldAt,
				getRootPart = getRootPart,
				goTo = goTo,
				goToField = goToField,
				input = input,
				localPlayer = localPlayer,
				reportStatus = reportStatus,
				setField = setField,
				useItems = useItems,
			})

			local function killStumpSnail(v127)
				if
					not (
						(not cfg.puffshrooms.enabled or not findPuffshroom())
						and (not cfg.sprouts.enabled or not findSprout())
						and not mobCooldown(monsterSpawners.StumpSnail)
					)
				then
					return
				end
				local stumpSnail = not v127
					and cfg.combat.demonmask
					and cfg.combat.dmwhitelist
					and cfg.combat.dmwhitelist["Stump Snail"]

				if stumpSnail then
					if not localPlayer.Character:FindFirstChild("Demon Mask") then
						equipAccessory("Demon Mask")
					end
				end

				if
					not stumpSnail
					and not (
						not cfg.convert.autoHoneyMask and not cfg.combat.demonmask
						or not (cfg.vars.movement == "Tween" or cfg.convert.defaultMask ~= "Demon Mask")
					)
				then
					if not localPlayer.Character:FindFirstChild(cfg.convert.defaultMask) then
						equipAccessory(cfg.convert.defaultMask)
					end
				end

				setField("Stump Field")
				goToField()

				if not state.stumpsnail or not state.stumpsnail.Parent or not state.stumpsnail.Parent.Parent then
					for k in pairs(tracked.stumpsnail) do
						local Target = k:FindFirstChild("Target")
						if not (not Target or not Target.Value or Target.Value.Name ~= localPlayer.Name) then
							state.stumpsnail = k.HumanoidRootPart
							break
						end
					end
				end

				if not state.stumpsnail then
					error("return", 0)
				end

				if not (not cfg.autofarm.autosprinkler or farmState.field == "Stump Field") then
					farmState:Handle()
				end

				local stumpSnail2 = cfg.combat.stingers
					and cfg.combat.wlstingers
					and cfg.combat.wlstingers["Stump Snail"]
				local stumpSnail3 = cfg.combat.starsaw and cfg.combat.wlstarsaw and cfg.combat.wlstarsaw["Stump Snail"]

				if not (not stumpSnail2 and not stumpSnail3) then
					useItems({ Skip = true, Stingers = stumpSnail2, Starsaw = stumpSnail3 })
				end

				if cfg.face.shiftlock then
					input:handleShiftLock(true)
				end

				farmStep({ avoid = { [state.stumpsnail.Position] = 25 }, skipoverlap = true })
				error("return", 0)
			end

			local runCombatTasks, runMobTasks, runAutoQuest

			do
				local function v130(v131, v132, v133)
					if v132 then
						for k in pairs(tracked.clouds) do
							local Plane = k:FindFirstChild("Plane")
							if not Plane or not ((v132 - Plane.Position).magnitude < 10) then
								continue
							end
							return true
						end
					end

					if not v133 then
						for k in pairs(tracked.windymob) do
							local value = k.Level.Value
							if
								cfg.combat.windymin <= value
								and value <= cfg.combat.windymax
								and (not v131 or getFieldAt(k.HumanoidRootPart.Position) == v131)
							then
								return true
							end
						end
					end
				end

				runCombatTasks = require("@s/features/combat/tasks")({
					cfg = function()
						return cfg
					end,
					tracked = function()
						return tracked
					end,
					toyUse = function()
						return toyUse
					end,
					logger = function()
						return logger
					end,
					state = function()
						return state
					end,
					monsterSpawners = function()
						return monsterSpawners
					end,
					buffs = function()
						return buffs
					end,
					vector = function()
						return vector
					end,
					nextMoveTime = function()
						return nextMoveTime
					end,
					setNextMoveTime = function(value)
						nextMoveTime = value
					end,
					RunService = RunService,
					walkTo = walkTo,
					getHumanoid = getHumanoid,
					localPlayer = localPlayer,
					farmStep = farmStep,
					goToField = goToField,
					reportStatus = reportStatus,
					discord = discord,
					distanceTo = distanceTo,
					mobCooldown = mobCooldown,
					equipAccessory = equipAccessory,
					goTo = goTo,
					setField = setField,
					getFieldAt = getFieldAt,
					v130 = v130,
					getRootPart = getRootPart,
					useItems = useItems,
					availableFields = availableFields,
					threads = threads,
					collectTarget = collectTarget,
					destroyTotems = destroyTotems,
					randomFieldPosition = randomFieldPosition,
					killCommando = killCommando,
					doAntChallenge = doAntChallenge,
					killMondo = killMondo,
					disableJumpRequests = disableJumpRequests,
					tokenPriority = tokenPriority,
				})

				local function v131(v132, v133)
					local spawner = monsterSpawners[v132]
					local v135 = monsterSpawners[v133]
					if not spawner or mobCooldown(spawner) then
						return
					end
					local cactusField = spawner.Name == "WerewolfCave" and workspace.FlowerZones["Cactus Field"]
						or getFieldAt(spawner.Position)

					if not cactusField or not availableFields[cactusField.Name] then
						logger.log("No field found for", cactusField.Name, "or field not unlocked")
						monsterSpawners[spawner.Name] = nil

						if v135 then
							monsterSpawners[v135.Name] = nil
						end

						return
					end

					local v136 = {}
					local v137 = 0
					local v138 = 0
					local v139 = string.find(spawner.Name, "ForestMantis") ~= nil
					local now, v140, v141 = os.clock()
					local v142 = {}

					for _, v143 in ipairs({ spawner, v135 }) do
						table.insert(v142, v143.MonsterType)
						v138 += 1

						threads:Add(v143.Name, function()
							while tracked do
								if not RunService.Heartbeat:Wait() then
									break
								end

								if not v143.timer.Visible then
									for k in pairs(tracked.mobs) do
										if string.find(k.Name, v143.MonsterType) then
											local HumanoidRootPart = k:FindFirstChild("HumanoidRootPart")

											if HumanoidRootPart then
												if
													not v141
													and getFieldAt(HumanoidRootPart.Position) == cactusField
												then
													v141 = true
												end

												v136[k] = HumanoidRootPart.Position
											end
										end
									end
								else
									v137 += 1
									break
								end
							end
						end)
					end

					reportStatus(3)
					setField(cactusField.Name)
					logger.log("Killing", table.concat(v142, ", "))

					while getFieldAt(getRootPart().Position) ~= currentField and os.clock() - now < 30 do
						if not RunService.Heartbeat:Wait() then
							break
						end
						local ok, result = pcall(goToField)

						if not ok and result ~= "return" then
							task.wait()
							logger.warn(result)
						end
					end

					local now2 = os.clock()

					while not v141 and os.clock() - now2 < 2 do
						RunService.Heartbeat:Wait()
					end

					if not v141 then
						setTimer(spawner.Name, os.time() + 300)
						return
					end
					local exitTo = nil

					while true do
						if v137 ~= v138 and os.clock() - now2 < 30 then
							if not RunService.Heartbeat:Wait() then
								exitTo = 1
								break
							elseif getFieldAt(getRootPart().Position) == cactusField then
								if v139 then
									if not v140 or v140 == "left" then
										walkTo(cactusField.Position - Vector3.new(0, 0, 15), true, 8)
										v140 = "right"
									else
										walkTo(cactusField.Position + Vector3.new(0, 0, 15), true, 8)
										v140 = "left"
									end
								end

								task.wait(0.5)
								disableJumpRequests()
								task.wait(1)
								continue
							end

							break
						else
							exitTo = 1
							break
						end
					end

					if exitTo ~= 1 then
						return
					end

					for _, v143 in pairs({ spawner, v135 }) do
						threads:Cancel(v143.Name .. "pos")
						threads:Cancel(v143.Name .. "timer")
					end

					for _, v143 in pairs(v136) do
						local stats = discord.stats
						stats["Total Bug Kills"] = stats["Total Bug Kills"] + 1
						farmFor({ ignoreprio = true, loot2 = true, loot = true, origin = v143, range = 25 }, 9)
					end

					return true
				end

				runMobTasks = require("@s/features/combat/mobs")(function()
					return cfg
				end, function()
					return state
				end, findPuffshroom, findSprout, v131)

				questData = require("@s/features/quests/data")(function()
					return logger
				end)

				local function v132(label)
					local v134 = 0
					local dialog = gameGui.Dialog
					local OnettWithStickers, imageLabel

					if label ~= "Onett" then
						OnettWithStickers = workspace.NPCs[label]
						imageLabel = OnettWithStickers.Platform.AlertPos.AlertGui.ImageLabel
					else
						OnettWithStickers = workspace.NPCs:FindFirstChild("Onett With Stickers") or workspace.NPCs.Onett
						imageLabel = OnettWithStickers.Platform.AlertPos.AlertGui.ImageLabel
					end

					if
						imageLabel.ImageTransparency == 0
						or not (label ~= "Polar Bear" or gameApi:Cache({ "NPCs", label }))
					then
						logger.log("Auto Quest: Claiming", label)
						local exitTo = nil

						while true do
							if
								not (v134 < 3)
								or not (
									imageLabel.ImageTransparency == 0
									or not (label ~= "Polar Bear" or gameApi:Cache({ "NPCs", label }))
								)
							then
								exitTo = 1
								break
							else
								if not RunService.Heartbeat:Wait() then
									exitTo = 1
									break
								else
									v134 += 1
									goTo(OnettWithStickers.Platform.Position, label)
									secureCall(gameApi.NPCs, localPlayer, OnettWithStickers)
									local now = os.clock()

									while not dialog.Visible and os.clock() - now < 2 do
										RunService.Heartbeat:Wait()
									end

									if dialog.Visible then
										questData.data = nil
										skipDialog(dialog, true)
										task.wait(0.5)
										continue
									end
								end

								break
							end
						end

						if exitTo ~= 1 then
							logger.warn("Failed to open", label, "dialog")
							return
						end
						questData.data = nil
						questData.data2 = nil
						questData.time = nil

						if
							v134 > 1
							and (not cfg.webhook.enabled or not cfg.webhook.questdone2 or cfg.webhook.url == "")
						then
							local stats = discord.stats
							stats["Quests Done"] = stats["Quests Done"] + 1
						end
					end
				end

				runAutoQuest = require("@s/features/quests/auto_quest")({
					questData = function()
						return questData
					end,
					state = function()
						return state
					end,
					gameApi = function()
						return gameApi
					end,
					cfg = function()
						return cfg
					end,
					monsterSpawners = function()
						return monsterSpawners
					end,
					secureCall = function()
						return secureCall
					end,
					inventory = function()
						return inventory
					end,
					logger = function()
						return logger
					end,
					cache = function()
						return cache
					end,
					toyUse = function()
						return toyUse
					end,
					tracked = function()
						return tracked
					end,
					buffs = function()
						return buffs
					end,
					handlers = function()
						return handlers
					end,
					localPlayer = localPlayer,
					mobCooldown = mobCooldown,
					input = input,
					v131 = v131,
					setField = setField,
					availableFields = availableFields,
					goTo = goTo,
					saveConfig = saveConfig,
					UserInputService = UserInputService,
					getAggroMobs = getAggroMobs,
					reportStatus = reportStatus,
					farmStep = farmStep,
					getTimer = getTimer,
					locations = locations,
					findMatch = findMatch,
					distanceTo = distanceTo,
					getFieldAt = getFieldAt,
					RunService = RunService,
					goToField = goToField,
					walkTo = walkTo,
					getRootPart = getRootPart,
					v132 = v132,
					farmPuffshroom = farmPuffshroom,
					Lighting = Lighting,
					getHumanoid = getHumanoid,
					controls = controls,
					doAntChallenge = doAntChallenge,
					killStumpSnail = killStumpSnail,
					setTimer = setTimer,
					windShrine = windShrine,
					useBlender = useBlender,
				})
			end

			local rbc = require("@s/features/rbc/challenge")({
				cfg = function()
					return cfg
				end,
				currentField = function()
					return currentField
				end,
				logger = function()
					return logger
				end,
				tracked = function()
					return tracked
				end,
				ReplicatedStorage = ReplicatedStorage,
				RunService = RunService,
				availableFields = availableFields,
				distanceTo = distanceTo,
				equipAccessory = equipAccessory,
				equipCollector = equipCollector,
				farmState = farmState,
				farmStep = farmStep,
				findMatch = findMatch,
				getAggroMobs = getAggroMobs,
				getFieldAt = getFieldAt,
				getHumanoid = getHumanoid,
				goToField = goToField,
				input = input,
				killMondo = killMondo,
				localPlayer = localPlayer,
				locations = locations,
				reportStatus = reportStatus,
				setField = setField,
				tokenPriority = tokenPriority,
				useItems = useItems,
			})

			local rbcAmuletCheck

			rbcAmuletCheck = require("@s/features/rbc/amulet_check")({
				cfg = function()
					return cfg
				end,
				inventory = function()
					return inventory
				end,
				toyUse = function()
					return toyUse
				end,
				buffs = function()
					return buffs
				end,
				tracked = function()
					return tracked
				end,
				gameApi = function()
					return gameApi
				end,
				state = function()
					return state
				end,
				logger = function()
					return logger
				end,
				ui = function()
					return ui
				end,
				monsterSpawners = function()
					return monsterSpawners
				end,
				secureCall = function()
					return secureCall
				end,
				currentField = function()
					return currentField
				end,
				rbc = rbc,
				findMatch = findMatch,
				RunService = RunService,
				getFieldAt = getFieldAt,
				localPlayer = localPlayer,
				input = input,
				controls = controls,
				convertHoney = convertHoney,
				shouldConvert = shouldConvert,
				farmState = farmState,
				mobCooldown = mobCooldown,
				useItems = useItems,
				farmStep = farmStep,
				handleAmuletPopup = handleAmuletPopup,
				getHumanoid = getHumanoid,
				useToyTimed = useToyTimed,
				questData = questData,
				availableFields = availableFields,
				distanceTo = distanceTo,
				reportStatus = reportStatus,
				setField = setField,
				goToField = goToField,
				getAggroMobs = getAggroMobs,
				Lighting = Lighting,
				goTo = goTo,
				bagPercent = bagPercent,
				equipAccessory = equipAccessory,
				equipCollector = equipCollector,
				locations = locations,
				killMondo = killMondo,
				ReplicatedStorage = ReplicatedStorage,
				runCombatTasks = runCombatTasks,
				farmPuffshroom = farmPuffshroom,
				nightMemoryMatch = nightMemoryMatch,
				farmSprouts = farmSprouts,
				runMobTasks = runMobTasks,
				planterRewards = planterRewards,
				useDispensers = useDispensers,
				gameGui = gameGui,
				skipDialog = skipDialog,
			})

			local function findPartyMob(targetField)
				local partyMobTrackers = {
					["Party Cogmower"] = "partycog",
					["Party Cogturret"] = "partycogturret",
					["Party Mechsquito"] = "partymech",
					["Party Mega Mechsquito"] = "partymegamech",
				}

				local closestMob = nil

				for _, mobName in ipairs({
					"Party Cogmower",
					"Party Cogturret",
					"Party Mechsquito",
					"Party Mega Mechsquito",
				}) do
					if not cfg.beesmas.partymobsbl2 or not cfg.beesmas.partymobsbl2[mobName] then
						for k in pairs(tracked[partyMobTrackers[mobName]]) do
							local Body = k:FindFirstChild("Body")

							if Body then
								local field = getFieldAt(Body.Position)

								if
									not (
										not field
										or not (
											not targetField and availableFields[field.Name]
											or field.Name == targetField
										)
									)
								then
									local distance = distanceTo(Body.Position)

									if not closestMob or distance < closestMob.d then
										closestMob = { name = mobName, d = distance, v = Body, field = field.Name }
									end
								end
							end
						end

						if not closestMob then
							continue
						end
						return closestMob
					end
				end
			end

			local doRoboParty

			doRoboParty = function()
				local partyMob = findPartyMob()

				if partyMob then
					if
						not (
							not cfg.combat.demonmask
							or not cfg.combat.dmwhitelist
							or not cfg.combat.dmwhitelist["Robo Party"]
						)
					then
						if not localPlayer.Character:FindFirstChild("Demon Mask") then
							equipAccessory("Demon Mask")
						end
					end

					local now = os.clock()
					local field = partyMob.field
					local name = partyMob.name
					logger.log("Robo Party: Killing", partyMob.name, "in", field)
					reportStatus(3)
					setField(field)

					while os.clock() - now < 4 do
						if not RunService.Heartbeat:Wait() then
							break
						end

						if partyMob then
							now = os.clock()
						end

						partyMob = findPartyMob(field)

						if not (not partyMob or partyMob.name == name) then
							logger.log("Robo Party: Killing", partyMob.name, "in", field)
							name = partyMob.name
						end

						if field ~= "Mountain Top Field" or not tracked.mondo then
							local avoidMap = {}
							goToField()

							if not (not cfg.autofarm.autosprinkler or farmState.field == field) then
								farmState:Handle()
							end

							for _, trackerKey in ipairs({ "partymech", "partycog", "partycogturret", "partymegamech" }) do
								for k in pairs(tracked[trackerKey]) do
									local Body = k:FindFirstChild("Body")

									if Body then
										avoidMap[Body.Position] = 20
									end
								end
							end

							local roboParty = cfg.combat.stingers
								and cfg.combat.wlstingers
								and cfg.combat.wlstingers["Robo Party"]
							local roboParty2 = cfg.combat.starsaw
								and cfg.combat.wlstarsaw
								and cfg.combat.wlstarsaw["Robo Party"]

							if not (not roboParty and not roboParty2) then
								useItems({ Skip = true, Stingers = roboParty, Starsaw = roboParty2 })
							end

							farmStep({
								loot = true,
								avoid = avoidMap,
								origin = partyMob and partyMob.v.Position or nil,
								range = partyMob and 34 or nil,
							})
						else
							killMondo(true, true)
						end
					end

					error("return", 0)
				end

				if not (not cfg.beesmas.partyspawn or not toyUse:Do("Robo Party Cake", true)) then
					if
						not (
							not cfg.combat.demonmask
							or not cfg.combat.dmwhitelist
							or not cfg.combat.dmwhitelist["Robo Party"]
						)
					then
						if not localPlayer.Character:FindFirstChild("Demon Mask") then
							equipAccessory("Demon Mask")
						end
					end

					if toyUse:Do("Robo Party Cake") then
						local now = os.clock()

						while not findPartyMob() and os.clock() - now < 8 do
							RunService.Heartbeat:Wait()
						end

						doRoboParty()
					end
				end
			end

			remoteData = require("@s/features/progression/init")({
				cfg = function()
					return cfg
				end,
				gameApi = function()
					return gameApi
				end,
				handlers = function()
					return handlers
				end,
				inventory = function()
					return inventory
				end,
				logger = function()
					return logger
				end,
				monsterSpawners = function()
					return monsterSpawners
				end,
				remoteData = function()
					return remoteData
				end,
				secureCall = function()
					return secureCall
				end,
				state = function()
					return state
				end,
				ReplicatedStorage = ReplicatedStorage,
				RunService = RunService,
				availableFields = availableFields,
				claimHive = claimHive,
				controls = controls,
				discord = discord,
				distanceTo = distanceTo,
				formatNumber = formatNumber,
				gameGui = gameGui,
				getHumanoid = getHumanoid,
				getTimer = getTimer,
				goTo = goTo,
				input = input,
				localPlayer = localPlayer,
				locations = locations,
				mobCooldown = mobCooldown,
				saveConfig = saveConfig,
				updateAvailableFields = updateAvailableFields,
				useBlender = useBlender,
			})

			local runFarmTasks = require("@s/tasks/farm_loop")({
				cfg = function()
					return cfg
				end,
				state = function()
					return state
				end,
				tracked = function()
					return tracked
				end,
				position = function()
					return position
				end,
				gameApi = function()
					return gameApi
				end,
				currentFieldName = function()
					return currentFieldName
				end,
				buffs = function()
					return buffs
				end,
				toyUse = function()
					return toyUse
				end,
				secureCall = function()
					return secureCall
				end,
				logger = function()
					return logger
				end,
				remoteData = function()
					return remoteData
				end,
				vector = function()
					return vector
				end,
				monsterSpawners = function()
					return monsterSpawners
				end,
				currentField = function()
					return currentField
				end,
				ui = function()
					return ui
				end,
				setField = setField,
				getRootPart = getRootPart,
				farmStep = farmStep,
				availableFields = availableFields,
				RunService = RunService,
				getFieldAt = getFieldAt,
				findMeteor = findMeteor,
				reportStatus = reportStatus,
				goToField = goToField,
				getAggroMobs = getAggroMobs,
				distanceTo = distanceTo,
				pickBoostedField = pickBoostedField,
				Lighting = Lighting,
				shouldConvert = shouldConvert,
				killStumpSnail = killStumpSnail,
				runAutoQuest = runAutoQuest,
				farmState = farmState,
				doRoboParty = doRoboParty,
				collectObject = function()
					return collectObject
				end,
				farmPuffshroom = farmPuffshroom,
				nightMemoryMatch = nightMemoryMatch,
				farmSprouts = farmSprouts,
				runMobTasks = runMobTasks,
				planterRewards = planterRewards,
				useDispensers = useDispensers,
				localPlayer = localPlayer,
				equipAccessory = equipAccessory,
				controls = controls,
				findPlanter = findPlanter,
				mobCooldown = mobCooldown,
				farmFor = farmFor,
				useItems = useItems,
				input = input,
				walkPattern = walkPattern,
				convertHoney = convertHoney,
			})

			autofarmLoop = function()
				while RunService.Heartbeat:Wait() do
					if not state.stop then
						if getHumanoid().Health == 0 then
							localPlayer.CharacterAdded:Wait()
							task.wait(1)
							state.stopface = nil
						else
							state.stopface = nil
						end

						local n, O = pcall(function()
							if cfg.rbc.enabled then
								rbcAmuletCheck()
							end

							closePopups()
							runCombatTasks()
							runFarmTasks()
						end)

						if not n and O ~= "return" and not string.find(O, "invalid key to 'next'", 1, true) then
							task.wait()
							logger.warn(O)
							task.wait(1)
						end
					end
				end
			end
		end

		ScreenGui.Destroying:Connect(function()
			local character = localPlayer.Character
			if character and character:FindFirstChild("Humanoid") and character:FindFirstChild("HumanoidRootPart") then
				stopMovement()
			end
			connections:CancelAll()
			threads:CancelAll()

			for k in pairs(tokenFilter.list) do
				restorefunction(k)
			end

			for _, uiPart in pairs(uiParts) do
				uiPart:Destroy()
			end

			if state.platform then
				state.platform:Destroy()
			end

			monsterSpawners = nil
			inventory = nil
			gameApi = nil
			buffs = nil
			tracked = nil
			cfg = nil
			state = nil
			toyUse = nil
			pathNodes = nil
			pathLinks = nil
			cannonLinks = nil
			jumpLinks = nil
			handlers = nil
			ui = nil
			logger = nil
			mobileToggleButton = nil
			if _G.atlas == ScreenGui then
				_G.atlas = nil
			end
			cleanupFinished = true
		end)

		connections:Add(
			"robloxmenu",
			getService("GuiService").MenuOpened:Connect(function()
				ScreenGui.Enabled = false
			end)
		)

		connections:Add(
			"robloxmenu2",
			getService("GuiService").MenuClosed:Connect(function()
				ScreenGui.Enabled = true
			end)
		)

		do
			local function onMacrowareAdded(descendant)
				if descendant.Name == "Macroware" then
					collectObject = nil
					ScreenGui:Destroy()
				end
			end

			local CoreGui = getService("CoreGui")
			connections:Add("scripts", CoreGui.DescendantAdded:Connect(onMacrowareAdded))
			local guiParents = { CoreGui }

			if gethui then
				local hui = gethui()
				table.insert(guiParents, hui)
				connections:Add("scripts2", hui.ChildAdded:Connect(onMacrowareAdded))
			end

			for _, guiParent in ipairs(guiParents) do
				if guiParent:FindFirstChild("Macroware") then
					collectObject = nil
					ScreenGui:Destroy()
				end
			end
		end

		coroutine.running()

		connections:Add(
			"antiafk",
			localPlayer.Idled:Connect(function()
				VirtualUser:Button2Down(Vector2.new(0, 0), workspace.CurrentCamera.CFrame)
				task.wait(1)
				VirtualUser:Button2Up(Vector2.new(0, 0), workspace.CurrentCamera.CFrame)
			end)
		)

		threads:Add("antistuck", function()
			local position2 = nil

			while task.wait(60) do
				if
					not cfg.autofarm.enabled
					or not (
						not state.stop
						and not not (distanceTo(localPlayer.SpawnPos.Value.Position, true) > 9)
						and not getFieldAt(getRootPart().Position)
						and (not cfg.combat.killcrab or not not (distanceTo(Vector3.new(-258, 106, 483)) > 30))
						and (not cfg.combat.killcommando or not not (distanceTo(Vector3.new(530, 68, 160)) > 50))
						and (not cfg.toys.windshrine and not cfg.combat.donatevials and not cfg.autoquest.windshrine or not not (distanceTo(
							workspace.NPCs["Wind Shrine"].Platform.Position
						) > 15))
						and (not cfg.toys.enabled or not gameGui.MinigameLayer.Visible)
						and (not cfg.combat.commandohelp or not not (distanceTo(Vector3.new(470, 49, 165)) > 15))
					)
				then
					position2 = nil
				elseif not position2 or not (distanceTo(position2) < 8) then
					position2 = getRootPart().Position
				else
					logger.warn("Character is stuck, resetting")
					getHumanoid().Health = 0
					position2 = nil

					if threads:Get("Autofarm") then
						threads:Cancel("Autofarm")
						stopMovement()

						if not state.stop and not (not cfg.autofarm.enabled or threads:Get("Autofarm")) then
							threads:Add("Autofarm", autofarmLoop)
						end
					end
				end
			end
		end)

		require("@s/ui/schema/home")(
			controls,
			threads,
			localPlayer,
			formatTime,
			formatNumber,
			autofarmLoop,
			stopMovement,
			function()
				return state
			end,
			function()
				return cfg
			end,
			function()
				return ui
			end,
			function()
				return honeyStats
			end
		)

		logger.log("Started")

		if not isfolder("atlas") then
			makefolder("atlas")
		end

		writefile("atlas/default.json", HttpService:JSONEncode(cfg))

		if selectedConfig then
			state.config = selectedConfigName
			mergeTable(cfg, selectedConfig)
		elseif isfile("atlas-" .. localPlayer.Name .. ".json") then
			local lastConfigName = readfile("atlas-" .. localPlayer.Name .. ".json")

			if isfile("atlas/" .. lastConfigName) then
				local ok, result = pcall(HttpService.JSONDecode, HttpService, readfile("atlas/" .. lastConfigName))

				if not ok then
					warn(result)
					ui.Notify("Config Error", "Failed to load config")
				else
					state.config = string.gsub(lastConfigName, "%.json$", "")
					mergeTable(cfg, result)
				end
			end
		end

		if not state.config then
			state.config = "Preset 1"

			if not isfile("atlas/Preset 1.json") then
				saveConfig()
			else
				local ok, result = pcall(HttpService.JSONDecode, HttpService, readfile("atlas/Preset 1.json"))

				if not ok then
					warn(result)
					ui.Notify("Config Error", "Failed to load config")
				else
					mergeTable(cfg, result)
				end
			end
		end

		if isfile("atlascache-" .. localPlayer.Name .. ".json") then
			local ok, result =
				pcall(HttpService.JSONDecode, HttpService, readfile("atlascache-" .. localPlayer.Name .. ".json"))

			if not ok then
				warn(result)
				ui.Notify("Timers Error", "Failed to load timers")
			else
				cache = result
				cache.WealthClock = nil
			end
		end

		if isfile("atlasplanters-" .. localPlayer.Name .. ".json") then
			local ok, timers =
				pcall(HttpService.JSONDecode, HttpService, readfile("atlasplanters-" .. localPlayer.Name .. ".json"))

			if not ok then
				warn(timers)
				ui.Notify("Timers Error", "Failed to load planter monthly timers")
			else
				planterInfo.timers = timers
			end
		end

		cfg.vars.movement = "Walk"
		cfg.combat.crabmethod = "Walk"
		cfg.combat.commandomethod = "Walk"

		local setupAttempts = 0

		while
			not (
				not (setupAttempts < 5) or not (not pcall(gameApi.SetupSecureCall) or not pcall(gameApi.Setup, gameApi))
			)
		do
			task.wait(0.1)
			setupAttempts += 1
		end

		if setupAttempts == 5 then
			local StarterGui = getService("StarterGui")
			return StarterGui:SetCore(
				"SendNotification",
				{ Title = "Warning", Text = "Your executor is not supported.", Duration = 10 }
			)
		end

		do
			local playerStats = gameApi:Cache()
			local userId = playerStats.UserId
			local loadTime = playerStats.LoadTime
			if
				not userId
				or tonumber(tostring(userId)) ~= userId
				or not (
					not (userId <= 0)
					and not (
						not loadTime
						or tonumber(tostring(loadTime)) ~= loadTime
						or not (
							not (loadTime < 1.7e9)
							and not (
								loadTime > 2e9
								or not (
									not isfunctionhooked(os.time)
									and not isfunctionhooked(os.date)
									and not isfunctionhooked(gameApi.ClientStatCache.Get)
								)
							)
						)
					)
				)
			then
				return
			end
			if localPlayer.UserId and localPlayer.UserId > 0 and userId == localPlayer.UserId then
				local userId2 = localPlayer.UserId

				if tonumber(tostring(localPlayer.UserId)) == userId2 then
					local totals = playerStats.Totals
					local honeyStarted = totals and type(totals.Honey) == "number"
					if honeyStarted then
						honeyStats.start(totals.Honey, totals.ChallengeHoney or 0, state.start)
					end
					threads:Add("Honey Stats", function()
						setthreadidentity(5)
						while task.wait(1) do
							local current = gameApi.ClientStatCache.Get(nil, "Totals")
							if current and type(current.Honey) == "number" then
								if honeyStarted then
									honeyStats.sample(current.Honey, current.ChallengeHoney or 0, os.clock())
								else
									honeyStats.start(current.Honey, current.ChallengeHoney or 0, state.start)
									honeyStarted = true
								end
							end
						end
					end)

					if not cache.Materials then
						cache.Materials = {}
					end

					if not state.beesmas then
						cfg.autoquest.beebear = false
						cfg.autoquest.gummybear = false
						cfg.autoquest.stickbug = false
						cfg.autoquest.xmas = false
						cfg.beesmas = {}
						saveConfig()
					end

					claimHive()
					if not cfg then
						return
					end
					updateAvailableFields()
					require("@s/ui/schema/farming")({
						cfg = function()
							return cfg
						end,
						state = function()
							return state
						end,
						tracked = function()
							return tracked
						end,
						gameApi = function()
							return gameApi
						end,
						ui = function()
							return ui
						end,
						secureCall = function()
							return secureCall
						end,
						HttpService = HttpService,
						RunService = RunService,
						autofarmLoop = autofarmLoop,
						availableFields = availableFields,
						connections = connections,
						controls = controls,
						patterns = patterns,
						questTasks = questTasks,
						saveConfig = saveConfig,
						setFacing = setFacing,
						stopMovement = stopMovement,
						threads = threads,
						tokenPriority = tokenPriority,
						watchBalloons = watchBalloons,
						watchBlooms = watchBlooms,
						watchClouds = watchClouds,
						watchDupedTokens = watchDupedTokens,
						watchFlames = watchFlames,
						watchFlowers = watchFlowers,
						watchLocalFX = watchLocalFX,
						watchNpcBees = watchNpcBees,
						watchStations = watchStations,
					})

					require("@s/ui/schema/combat")({
						controls = controls,
						threads = threads,
						mobCooldown = mobCooldown,
						watchNpcBees = watchNpcBees,
						watchClouds = watchClouds,
						watchRbcMobs = watchRbcMobs,
						state = function()
							return state
						end,
						tracked = function()
							return tracked
						end,
						monsterSpawners = function()
							return monsterSpawners
						end,
					})

					require("@s/ui/schema/quests")({
						controls = controls,
						state = function()
							return state
						end,
						watchFlowers = watchFlowers,
						watchDupedTokens = watchDupedTokens,
						watchAlerts = watchAlerts,
					})

					require("@s/ui/schema/planters")({
						controls = controls,
						cfg = function()
							return cfg
						end,
						tracked = function()
							return tracked
						end,
						logger = function()
							return logger
						end,
						threads = threads,
						planterInfo = planterInfo,
						availableFields = availableFields,
						planterTimeLeft = planterTimeLeft,
					})

					require("@s/ui/schema/toys")({
						cfg = function()
							return cfg
						end,
						state = function()
							return state
						end,
						tracked = function()
							return tracked
						end,
						gameApi = function()
							return gameApi
						end,
						ui = function()
							return ui
						end,
						inventory = function()
							return inventory
						end,
						toyUse = function()
							return toyUse
						end,
						remoteData = function()
							return remoteData
						end,
						secureCall = function()
							return secureCall
						end,
						setCache = function(value)
							cache = value
						end,
						HttpService = HttpService,
						ReplicatedStorage = ReplicatedStorage,
						controls = controls,
						availableFields = availableFields,
						connections = connections,
						threads = threads,
						tokenFilter = tokenFilter,
						saveConfig = saveConfig,
						stopMovement = stopMovement,
						autoGiftedBasic = autoGiftedBasic,
						autoMoonAmulet = autoMoonAmulet,
						autoMutations = autoMutations,
						autoRoyalJelly = autoRoyalJelly,
						autoStarAmulet = autoStarAmulet,
						formatNumber = formatNumber,
						memoryMatch = memoryMatch,
						watchAlerts = watchAlerts,
					})

					require("@s/ui/schema/rbc")({
						cfg = function()
							return cfg
						end,
						state = function()
							return state
						end,
						ui = function()
							return ui
						end,
						controls = controls,
						watchRbcMobs = watchRbcMobs,
						watchLocalFX = watchLocalFX,
					})

					require("@s/ui/schema/webhook")({
						cfg = function()
							return cfg
						end,
						inventory = function()
							return inventory
						end,
						state = function()
							return state
						end,
						ui = function()
							return ui
						end,
						gameApi = function()
							return gameApi
						end,
						secureCall = function()
							return secureCall
						end,
						controls = controls,
						discord = discord,
						threads = threads,
						watchAlerts = watchAlerts,
						saveConfig = saveConfig,
						tokenFilter = tokenFilter,
						nextThreadId = function()
							threadCount += 1
							return threadCount
						end,
					})

					require("@s/ui/schema/config")({
						cfg = function()
							return cfg
						end,
						state = function()
							return state
						end,
						ui = function()
							return ui
						end,
						cleanupFinished = function()
							return cleanupFinished
						end,
						controls = controls,
						setCannonPaths = setCannonPaths,
						setJumpPaths = setJumpPaths,
						HttpService = HttpService,
						localPlayer = localPlayer,
						RunService = RunService,
						ScreenGui = ScreenGui,
						executorIdentity = executorIdentity,
						runRatlas = runRatlas,
						notifyRatlasError = notifyRatlasError,
						getUrl = getUrl,
					})

					require("@s/ui/schema/debug")({
						cfg = function()
							return cfg
						end,
						state = function()
							return state
						end,
						tracked = function()
							return tracked
						end,
						ui = function()
							return ui
						end,
						logger = function()
							return logger
						end,
						gameApi = function()
							return gameApi
						end,
						pathNodes = function()
							return pathNodes
						end,
						pathLinks = function()
							return pathLinks
						end,
						controls = controls,
						connections = connections,
						tokenFilter = tokenFilter,
						saveConfig = saveConfig,
						watchLocalFX = watchLocalFX,
						ScreenGui = ScreenGui,
						localPlayer = localPlayer,
						RunService = RunService,
						ReplicatedStorage = ReplicatedStorage,
						Lighting = Lighting,
						nextThreadId = function()
							threadCount += 1
							return threadCount
						end,
					})

					return true
				end
			end
		end
	end)
	_G.loading = nil

	if not ok then
		notifyRatlasError("Failed to start: " .. tostring(result))
	elseif selectedConfig and result ~= true then
		notifyRatlasError("Failed to load the selected config")
	end
end

runRatlas()
