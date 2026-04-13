local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local WAIT_TIMEOUT = 10

local function waitForRequiredChild(parent, childName)
	local child = parent:WaitForChild(childName, WAIT_TIMEOUT)

	if child then
		return child
	end

	error(string.format("Missing required object '%s' under '%s'.", childName, parent:GetFullName()))
end

local function formatNumber(value)
	local formatted = tostring(math.floor(value))
	local replacements

	repeat
		formatted, replacements = formatted:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
	until replacements == 0

	return formatted
end

local function createGuiObject(className, name, parent, properties)
	local guiObject = Instance.new(className)
	guiObject.Name = name

	for propertyName, propertyValue in pairs(properties or {}) do
		guiObject[propertyName] = propertyValue
	end

	guiObject.Parent = parent

	return guiObject
end

local function addCorner(parent, radius)
	return createGuiObject("UICorner", "Corner", parent, {
		CornerRadius = UDim.new(0, radius),
	})
end

local function addStroke(parent, color, thickness, transparency)
	return createGuiObject("UIStroke", "Stroke", parent, {
		Color = color,
		Thickness = thickness,
		Transparency = transparency or 0,
	})
end

local function addGradient(parent, rotation, colors)
	return createGuiObject("UIGradient", "Gradient", parent, {
		Rotation = rotation,
		Color = colors,
	})
end

local function addPadding(parent, left, top, right, bottom)
	return createGuiObject("UIPadding", "Padding", parent, {
		PaddingLeft = UDim.new(0, left),
		PaddingTop = UDim.new(0, top),
		PaddingRight = UDim.new(0, right),
		PaddingBottom = UDim.new(0, bottom),
	})
end

local upgradeDescriptions = {
	small_town = "Fresh roads, tiny homes, and the first proud citizens.",
	city_growth = "Bustling districts and stronger production everywhere.",
	national_funding = "Major projects that turn population into real nation-building.",
	county_expansion = "New county lines bring more land, farms, and room to grow.",
	state_borders = "Formal borders help your population form stronger countries.",
	highway_grid = "Roads spread fast and multiply how countries feed the economy.",
	regional_union = "Neighboring regions merge into a stronger economic bloc.",
	continental_claim = "Massive expansion pushes country count and economy higher.",
	world_power = "Global influence makes your economy multiply everything faster.",
	planetary_reach = "Population, countries, and economy all explode upward.",
}

local countryEvolutionStages = {
	{
		requiredCountries = 1,
		name = "Single Nation",
		description = "One country stands alone under your flag.",
	},
	{
		requiredCountries = 5,
		name = "City-State Ring",
		description = "Nearby city-states start answering to your capital.",
	},
	{
		requiredCountries = 15,
		name = "Kingdom",
		description = "Your lands spread wide enough to act as one realm.",
	},
	{
		requiredCountries = 40,
		name = "Republic",
		description = "Your government becomes organized enough to manage many borders.",
	},
	{
		requiredCountries = 100,
		name = "Federation",
		description = "Multiple countries now move together under one union.",
	},
	{
		requiredCountries = 250,
		name = "Empire",
		description = "Your banner becomes a continental force with massive reach.",
	},
	{
		requiredCountries = 700,
		name = "Superpower",
		description = "Your countries shape trade, power, and influence across the globe.",
	},
	{
		requiredCountries = 1800,
		name = "World Union",
		description = "Almost every major region now feeds into one giant system.",
	},
	{
		requiredCountries = 5000,
		name = "Planetary State",
		description = "Your nation has scaled so far it feels larger than the planet itself.",
	},
}

local shopItems = require(waitForRequiredChild(ReplicatedStorage, "ShopItems"))

local remotesFolder = waitForRequiredChild(ReplicatedStorage, "CountryRemotes")
local clickCountryEvent = waitForRequiredChild(remotesFolder, "ClickCountry")
local buyUpgradeFunction = waitForRequiredChild(remotesFolder, "BuyCountryUpgrade")

local player = Players.LocalPlayer
local playerGui = waitForRequiredChild(player, "PlayerGui")
local leaderstats = waitForRequiredChild(player, "leaderstats")
local countryValue = waitForRequiredChild(leaderstats, "Population")
local countriesValue = waitForRequiredChild(leaderstats, "Countries")
local economyValue = waitForRequiredChild(leaderstats, "Economy")
local squareMilesValue = waitForRequiredChild(leaderstats, "SquareMiles")
local countryPerClickValue = waitForRequiredChild(player, "PopulationPerClick")
local economyMultiplierValue = waitForRequiredChild(player, "EconomyMultiplier")
local upgradeCountsFolder = waitForRequiredChild(player, "UpgradeCounts")

local screenGui = playerGui:FindFirstChild("CountryClickerGui")

if not screenGui then
	screenGui = Instance.new("ScreenGui")
	screenGui.Name = "CountryClickerGui"
	screenGui.ResetOnSpawn = false
	screenGui.Parent = playerGui
end

screenGui.IgnoreGuiInset = true
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 10

for _, childName in ipairs({ "Backdrop", "RootFrame" }) do
	local existingChild = screenGui:FindFirstChild(childName)

	if existingChild then
		existingChild:Destroy()
	end
end

local backdrop = createGuiObject("Frame", "Backdrop", screenGui, {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromRGB(51, 31, 20),
	BorderSizePixel = 0,
})
addGradient(backdrop, 90, ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(68, 41, 26)),
	ColorSequenceKeypoint.new(0.45, Color3.fromRGB(101, 63, 36)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(45, 27, 18)),
}))

local backdropGlowTop = createGuiObject("Frame", "GlowTop", backdrop, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.15, 0, 0.18, 0),
	Size = UDim2.fromOffset(520, 520),
	BackgroundColor3 = Color3.fromRGB(221, 157, 90),
	BackgroundTransparency = 0.76,
	BorderSizePixel = 0,
})
addCorner(backdropGlowTop, 999)

local backdropGlowBottom = createGuiObject("Frame", "GlowBottom", backdrop, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.82, 0, 0.82, 0),
	Size = UDim2.fromOffset(620, 620),
	BackgroundColor3 = Color3.fromRGB(123, 78, 42),
	BackgroundTransparency = 0.82,
	BorderSizePixel = 0,
})
addCorner(backdropGlowBottom, 999)

local rootFrame = createGuiObject("Frame", "RootFrame", screenGui, {
	Size = UDim2.new(1, -40, 1, -40),
	Position = UDim2.fromOffset(20, 20),
	BackgroundTransparency = 1,
})

local headerFrame = createGuiObject("Frame", "HeaderFrame", rootFrame, {
	BackgroundColor3 = Color3.fromRGB(68, 41, 24),
	BorderSizePixel = 0,
})
addCorner(headerFrame, 24)
addStroke(headerFrame, Color3.fromRGB(210, 166, 101), 2, 0.25)

local headerInner = createGuiObject("Frame", "HeaderInner", headerFrame, {
	Position = UDim2.fromOffset(7, 7),
	Size = UDim2.new(1, -14, 1, -14),
	BackgroundColor3 = Color3.fromRGB(223, 190, 138),
	BorderSizePixel = 0,
})
addCorner(headerInner, 20)
addGradient(headerInner, 90, ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(236, 210, 165)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(196, 153, 102)),
}))
addPadding(headerInner, 20, 16, 20, 16)

local titleLabel = createGuiObject("TextLabel", "TitleLabel", headerInner, {
	Size = UDim2.new(0.48, 0, 0, 36),
	BackgroundTransparency = 1,
	Font = Enum.Font.Fantasy,
	Text = "Population Clicker",
	TextColor3 = Color3.fromRGB(77, 43, 24),
	TextSize = 32,
	TextXAlignment = Enum.TextXAlignment.Left,
})

local subtitleLabel = createGuiObject("TextLabel", "SubtitleLabel", headerInner, {
	Position = UDim2.fromOffset(0, 40),
	Size = UDim2.new(0.48, 0, 0, 40),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	Text = "Click for Population, grow Countries, print Economy, and scale everything upward.",
	TextColor3 = Color3.fromRGB(93, 58, 33),
	TextSize = 18,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
})

local statStrip = createGuiObject("Frame", "StatStrip", headerInner, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, 0, 0, 0),
	Size = UDim2.new(0.47, 0, 1, 0),
	BackgroundTransparency = 1,
})

local function createStatCard(name, positionScale)
	local statCard = createGuiObject("Frame", name .. "Card", statStrip, {
		Position = UDim2.new(positionScale, 0, 0, 0),
		Size = UDim2.new(0.315, 0, 1, 0),
		BackgroundColor3 = Color3.fromRGB(109, 66, 36),
		BackgroundTransparency = 0.08,
		BorderSizePixel = 0,
	})
	addCorner(statCard, 18)
	addStroke(statCard, Color3.fromRGB(255, 228, 181), 1.5, 0.45)
	addGradient(statCard, 90, ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(130, 81, 48)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(90, 52, 30)),
	}))

	local label = createGuiObject("TextLabel", "Label", statCard, {
		Position = UDim2.fromOffset(14, 10),
		Size = UDim2.new(1, -28, 0, 18),
		BackgroundTransparency = 1,
		Font = Enum.Font.Garamond,
		TextColor3 = Color3.fromRGB(255, 228, 190),
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Left,
	})

	local valueLabel = createGuiObject("TextLabel", "Value", statCard, {
		Position = UDim2.fromOffset(14, 30),
		Size = UDim2.new(1, -28, 0, 32),
		BackgroundTransparency = 1,
		Font = Enum.Font.Fantasy,
		TextColor3 = Color3.fromRGB(255, 247, 229),
		TextSize = 28,
		TextXAlignment = Enum.TextXAlignment.Left,
	})

	return statCard, label, valueLabel
end

local totalCard, totalLabel, totalValueLabel = createStatCard("Total", 0)
totalLabel.Text = "Population"

local perClickCard, perClickLabel, perClickValueLabel = createStatCard("PerClick", 0.342)
perClickLabel.Text = "Countries"

local squareMilesCard, squareMilesLabel, squareMilesValueLabel = createStatCard("SquareMiles", 0.684)
squareMilesLabel.Text = "Economy"

local bodyFrame = createGuiObject("Frame", "BodyFrame", rootFrame, {
	BackgroundTransparency = 1,
})

local countryPanel = createGuiObject("Frame", "CountryPanel", bodyFrame, {
	BackgroundColor3 = Color3.fromRGB(68, 41, 24),
	BorderSizePixel = 0,
})
addCorner(countryPanel, 28)
addStroke(countryPanel, Color3.fromRGB(196, 154, 97), 2, 0.24)

local countryInner = createGuiObject("Frame", "CountryInner", countryPanel, {
	Position = UDim2.fromOffset(8, 8),
	Size = UDim2.new(1, -16, 1, -16),
	BackgroundColor3 = Color3.fromRGB(84, 53, 33),
	BorderSizePixel = 0,
})
addCorner(countryInner, 22)
addGradient(countryInner, 90, ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(101, 63, 37)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(61, 38, 24)),
}))
addPadding(countryInner, 18, 18, 18, 18)

local countryTitle = createGuiObject("TextLabel", "CountryTitle", countryInner, {
	Size = UDim2.new(1, 0, 0, 34),
	BackgroundTransparency = 1,
	Font = Enum.Font.Fantasy,
	Text = "Country Evolution",
	TextColor3 = Color3.fromRGB(255, 236, 198),
	TextSize = 28,
	TextXAlignment = Enum.TextXAlignment.Left,
})

local countrySubtitle = createGuiObject("TextLabel", "CountrySubtitle", countryInner, {
	Position = UDim2.fromOffset(0, 36),
	Size = UDim2.new(1, 0, 0, 42),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	Text = "Start with one country, then grow into stronger forms as your countries climb higher.",
	TextColor3 = Color3.fromRGB(222, 201, 165),
	TextSize = 17,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
})

local countryCurrentCard = createGuiObject("Frame", "CountryCurrentCard", countryInner, {
	Position = UDim2.fromOffset(0, 86),
	Size = UDim2.new(1, 0, 0, 150),
	BackgroundColor3 = Color3.fromRGB(133, 86, 49),
	BorderSizePixel = 0,
})
addCorner(countryCurrentCard, 22)
addGradient(countryCurrentCard, 90, ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(163, 109, 65)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(112, 69, 41)),
}))
addStroke(countryCurrentCard, Color3.fromRGB(255, 223, 167), 1.8, 0.3)

local countryCurrentTitle = createGuiObject("TextLabel", "CountryCurrentTitle", countryCurrentCard, {
	Position = UDim2.fromOffset(16, 12),
	Size = UDim2.new(1, -32, 0, 20),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	Text = "Current Form",
	TextColor3 = Color3.fromRGB(255, 231, 191),
	TextSize = 18,
	TextXAlignment = Enum.TextXAlignment.Left,
})

local countryCurrentName = createGuiObject("TextLabel", "CountryCurrentName", countryCurrentCard, {
	Position = UDim2.fromOffset(16, 32),
	Size = UDim2.new(1, -32, 0, 34),
	BackgroundTransparency = 1,
	Font = Enum.Font.Fantasy,
	TextColor3 = Color3.fromRGB(255, 246, 226),
	TextSize = 30,
	TextXAlignment = Enum.TextXAlignment.Left,
})

local countryCurrentRequirement = createGuiObject("TextLabel", "CountryCurrentRequirement", countryCurrentCard, {
	Position = UDim2.fromOffset(16, 66),
	Size = UDim2.new(1, -32, 0, 18),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	TextColor3 = Color3.fromRGB(248, 228, 194),
	TextSize = 16,
	TextXAlignment = Enum.TextXAlignment.Left,
})

local countryCurrentDescription = createGuiObject("TextLabel", "CountryCurrentDescription", countryCurrentCard, {
	Position = UDim2.fromOffset(16, 88),
	Size = UDim2.new(1, -32, 0, 30),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	TextColor3 = Color3.fromRGB(255, 240, 220),
	TextSize = 16,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
})

local countryProgressTrack = createGuiObject("Frame", "CountryProgressTrack", countryCurrentCard, {
	Position = UDim2.new(0, 16, 1, -28),
	Size = UDim2.new(1, -32, 0, 12),
	BackgroundColor3 = Color3.fromRGB(83, 50, 29),
	BorderSizePixel = 0,
})
addCorner(countryProgressTrack, 999)

local countryProgressFill = createGuiObject("Frame", "CountryProgressFill", countryProgressTrack, {
	Size = UDim2.new(0, 0, 1, 0),
	BackgroundColor3 = Color3.fromRGB(247, 208, 123),
	BorderSizePixel = 0,
})
addCorner(countryProgressFill, 999)
addGradient(countryProgressFill, 0, ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 226, 150)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(218, 154, 73)),
}))

local countryProgressLabel = createGuiObject("TextLabel", "CountryProgressLabel", countryCurrentCard, {
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -16, 1, -34),
	Size = UDim2.fromOffset(180, 18),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	TextColor3 = Color3.fromRGB(255, 236, 206),
	TextSize = 15,
	TextXAlignment = Enum.TextXAlignment.Right,
})

local countryScroll = createGuiObject("ScrollingFrame", "CountryScroll", countryInner, {
	Position = UDim2.fromOffset(0, 248),
	Size = UDim2.new(1, 0, 1, -248),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	ScrollBarImageColor3 = Color3.fromRGB(255, 214, 145),
	CanvasSize = UDim2.fromOffset(0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
})

local countryLayout = createGuiObject("UIListLayout", "Layout", countryScroll, {
	Padding = UDim.new(0, 10),
	SortOrder = Enum.SortOrder.LayoutOrder,
})

addPadding(countryScroll, 2, 2, 2, 10)

local clickPanel = createGuiObject("Frame", "ClickPanel", bodyFrame, {
	BackgroundColor3 = Color3.fromRGB(68, 41, 24),
	BorderSizePixel = 0,
})
addCorner(clickPanel, 28)
addStroke(clickPanel, Color3.fromRGB(196, 154, 97), 2, 0.24)

local clickInner = createGuiObject("Frame", "ClickInner", clickPanel, {
	Position = UDim2.fromOffset(8, 8),
	Size = UDim2.new(1, -16, 1, -16),
	BackgroundColor3 = Color3.fromRGB(219, 183, 126),
	BorderSizePixel = 0,
})
addCorner(clickInner, 22)
addGradient(clickInner, 90, ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(242, 221, 185)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(197, 153, 100)),
}))
addPadding(clickInner, 22, 20, 22, 20)

local clickHeaderLabel = createGuiObject("TextLabel", "ClickHeaderLabel", clickInner, {
	Size = UDim2.new(1, 0, 0, 26),
	BackgroundTransparency = 1,
	Font = Enum.Font.Fantasy,
	Text = "The Nation",
	TextColor3 = Color3.fromRGB(90, 54, 31),
	TextSize = 24,
	TextXAlignment = Enum.TextXAlignment.Center,
})

local heroCountryValue = createGuiObject("TextLabel", "HeroCountryValue", clickInner, {
	Position = UDim2.fromOffset(0, 26),
	Size = UDim2.new(1, 0, 0, 46),
	BackgroundTransparency = 1,
	Font = Enum.Font.Fantasy,
	TextColor3 = Color3.fromRGB(74, 40, 21),
	TextSize = 42,
	TextXAlignment = Enum.TextXAlignment.Center,
})

local heroCountryCaption = createGuiObject("TextLabel", "HeroCountryCaption", clickInner, {
	Position = UDim2.fromOffset(0, 68),
	Size = UDim2.new(1, 0, 0, 24),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	Text = "Population builds Countries. Countries produce Economy.",
	TextColor3 = Color3.fromRGB(109, 68, 40),
	TextSize = 18,
	TextXAlignment = Enum.TextXAlignment.Center,
})

local clickButtonShadow = createGuiObject("Frame", "ClickButtonShadow", clickInner, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.56, 12),
	Size = UDim2.new(0.64, 0, 0.4, 0),
	BackgroundColor3 = Color3.fromRGB(74, 42, 22),
	BackgroundTransparency = 0.35,
	BorderSizePixel = 0,
})
addCorner(clickButtonShadow, 26)
createGuiObject("UISizeConstraint", "SizeConstraint", clickButtonShadow, {
	MinSize = Vector2.new(260, 160),
	MaxSize = Vector2.new(430, 280),
	Parent = clickButtonShadow,
})

local clickButton = createGuiObject("TextButton", "ClickButton", clickInner, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.56, 0),
	Size = UDim2.new(0.64, 0, 0.4, 0),
	BackgroundColor3 = Color3.fromRGB(187, 42, 42),
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Text = "",
})
addCorner(clickButton, 24)
createGuiObject("UISizeConstraint", "SizeConstraint", clickButton, {
	MinSize = Vector2.new(260, 160),
	MaxSize = Vector2.new(430, 280),
	Parent = clickButton,
})
addGradient(clickButton, 90, ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(220, 59, 59)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(241, 238, 229)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(44, 93, 176)),
}))
local clickButtonStroke = addStroke(clickButton, Color3.fromRGB(255, 224, 182), 3, 0.18)

local buttonScale = createGuiObject("UIScale", "Scale", clickButton, {
	Scale = 1,
})

local clickRing = createGuiObject("Frame", "Ring", clickButton, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.new(1, -16, 1, -16),
	BackgroundTransparency = 1,
})
addCorner(clickRing, 20)
addStroke(clickRing, Color3.fromRGB(118, 60, 32), 4, 0.28)

local clickCore = createGuiObject("Frame", "Core", clickButton, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.new(1, -40, 1, -38),
	BackgroundColor3 = Color3.fromRGB(246, 240, 227),
	BackgroundTransparency = 0.18,
	BorderSizePixel = 0,
})
addCorner(clickCore, 18)
addGradient(clickCore, 90, ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 252, 245)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(224, 231, 247)),
}))

local flagPole = createGuiObject("Frame", "FlagPole", clickButton, {
	Position = UDim2.new(0, 18, 0, 16),
	Size = UDim2.new(0, 12, 1, -32),
	BackgroundColor3 = Color3.fromRGB(120, 79, 47),
	BorderSizePixel = 0,
	ZIndex = 3,
})
addCorner(flagPole, 6)
addGradient(flagPole, 0, ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(154, 107, 68)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(98, 61, 36)),
}))

local flagPoleTop = createGuiObject("Frame", "FlagPoleTop", clickButton, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0, 24, 0, 16),
	Size = UDim2.fromOffset(20, 20),
	BackgroundColor3 = Color3.fromRGB(231, 189, 101),
	BorderSizePixel = 0,
	ZIndex = 4,
})
addCorner(flagPoleTop, 999)

local flagCanvas = createGuiObject("Frame", "FlagCanvas", clickButton, {
	Position = UDim2.new(0, 34, 0, 22),
	Size = UDim2.new(1, -52, 1, -44),
	BackgroundColor3 = Color3.fromRGB(197, 53, 53),
	BorderSizePixel = 0,
	ZIndex = 2,
})
addCorner(flagCanvas, 16)
addGradient(flagCanvas, 90, ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(229, 69, 69)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(244, 242, 235)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(58, 104, 191)),
}))

local function createFlagStripe(name, yScale, color)
	local stripe = createGuiObject("Frame", name, flagCanvas, {
		Position = UDim2.new(0, 0, yScale, 0),
		Size = UDim2.new(1, 0, 0.22, 0),
		BackgroundColor3 = color,
		BackgroundTransparency = 0.18,
		BorderSizePixel = 0,
		ZIndex = 3,
	})

	if yScale == 0 or yScale > 0.5 then
		addCorner(stripe, 16)
	end
end

createFlagStripe("TopStripe", 0, Color3.fromRGB(211, 58, 58))
createFlagStripe("MidStripe", 0.39, Color3.fromRGB(245, 244, 238))
createFlagStripe("BottomStripe", 0.78, Color3.fromRGB(58, 104, 191))

local emblem = createGuiObject("TextLabel", "Emblem", flagCanvas, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.68, 0.5),
	Size = UDim2.fromOffset(74, 74),
	BackgroundTransparency = 1,
	Font = Enum.Font.Fantasy,
	Text = "★",
	TextColor3 = Color3.fromRGB(246, 209, 117),
	TextSize = 54,
	TextStrokeColor3 = Color3.fromRGB(118, 60, 32),
	TextStrokeTransparency = 0.45,
	ZIndex = 4,
})

local clickButtonTitle = createGuiObject("TextLabel", "ButtonTitle", clickButton, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.58, 0, 0.38, 0),
	Size = UDim2.new(0.46, 0, 0, 46),
	BackgroundTransparency = 1,
	Font = Enum.Font.Fantasy,
	Text = "Grow Population",
	TextColor3 = Color3.fromRGB(88, 42, 28),
	TextSize = 26,
	TextWrapped = true,
	ZIndex = 4,
})

local clickButtonSubtext = createGuiObject("TextLabel", "ButtonSubtext", clickButton, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.58, 0, 0.66, 0),
	Size = UDim2.new(0.46, 0, 0, 36),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	Text = "Grow Population",
	TextColor3 = Color3.fromRGB(99, 60, 37),
	TextSize = 16,
	TextWrapped = true,
	ZIndex = 4,
})

local clickEffects = createGuiObject("Frame", "ClickEffects", clickInner, {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
})

local statusFrame = createGuiObject("Frame", "StatusFrame", clickInner, {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -4),
	Size = UDim2.new(1, 0, 0, 56),
	BackgroundColor3 = Color3.fromRGB(102, 62, 35),
	BackgroundTransparency = 0.08,
	BorderSizePixel = 0,
})
addCorner(statusFrame, 18)
addGradient(statusFrame, 90, ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(123, 76, 45)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(89, 53, 30)),
}))

local statusLabel = createGuiObject("TextLabel", "StatusLabel", statusFrame, {
	Position = UDim2.fromOffset(18, 8),
	Size = UDim2.new(1, -36, 1, -16),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	TextColor3 = Color3.fromRGB(255, 236, 198),
	TextSize = 18,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextYAlignment = Enum.TextYAlignment.Center,
})

local shopPanel = createGuiObject("Frame", "ShopPanel", bodyFrame, {
	BackgroundColor3 = Color3.fromRGB(68, 41, 24),
	BorderSizePixel = 0,
})
addCorner(shopPanel, 28)
addStroke(shopPanel, Color3.fromRGB(196, 154, 97), 2, 0.24)

local shopInner = createGuiObject("Frame", "ShopInner", shopPanel, {
	Position = UDim2.fromOffset(8, 8),
	Size = UDim2.new(1, -16, 1, -16),
	BackgroundColor3 = Color3.fromRGB(84, 53, 33),
	BorderSizePixel = 0,
})
addCorner(shopInner, 22)
addGradient(shopInner, 90, ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(96, 60, 37)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(63, 39, 25)),
}))
addPadding(shopInner, 18, 18, 18, 18)

local shopTitle = createGuiObject("TextLabel", "ShopTitle", shopInner, {
	Size = UDim2.new(1, 0, 0, 34),
	BackgroundTransparency = 1,
	Font = Enum.Font.Fantasy,
	Text = "Upgrade Shop",
	TextColor3 = Color3.fromRGB(255, 236, 198),
	TextSize = 28,
	TextXAlignment = Enum.TextXAlignment.Left,
})

local shopSubtitle = createGuiObject("TextLabel", "ShopSubtitle", shopInner, {
	Position = UDim2.fromOffset(0, 36),
	Size = UDim2.new(1, -120, 0, 42),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	Text = "Warm, expensive, and always hungry. Buy the next highlighted upgrade to speed everything up.",
	TextColor3 = Color3.fromRGB(222, 201, 165),
	TextSize = 17,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
})

local shopProgressPill = createGuiObject("Frame", "ShopProgressPill", shopInner, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, 0, 0, 2),
	Size = UDim2.fromOffset(104, 34),
	BackgroundColor3 = Color3.fromRGB(160, 106, 56),
	BorderSizePixel = 0,
})
addCorner(shopProgressPill, 16)
addGradient(shopProgressPill, 90, ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(189, 133, 77)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(129, 82, 45)),
}))

local shopProgressLabel = createGuiObject("TextLabel", "ShopProgressLabel", shopProgressPill, {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Font = Enum.Font.Fantasy,
	TextColor3 = Color3.fromRGB(255, 243, 223),
	TextSize = 18,
})

local shopScroll = createGuiObject("ScrollingFrame", "ShopScroll", shopInner, {
	Position = UDim2.fromOffset(0, 90),
	Size = UDim2.new(1, 0, 1, -90),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 7,
	ScrollBarImageColor3 = Color3.fromRGB(255, 214, 145),
	CanvasSize = UDim2.fromOffset(0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
})

local shopLayout = createGuiObject("UIListLayout", "Layout", shopScroll, {
	Padding = UDim.new(0, 12),
	SortOrder = Enum.SortOrder.LayoutOrder,
})

addPadding(shopScroll, 2, 2, 2, 10)

local lastStatusMessage = "Tap the flag to grow Population and start the whole chain."
local upgradeButtons = {}
local countryStageCards = {}
local updateShopDisplay
local playButtonBounce
local showFloatingGain

local function getUpgradeOwnedCount(upgradeId)
	local countValue = upgradeCountsFolder:FindFirstChild(upgradeId)

	if countValue then
		return countValue.Value
	end

	return 0
end

local function getCurrentUpgradePrice(item)
	local ownedCount = getUpgradeOwnedCount(item.id)
	return math.floor(item.price * ((item.priceMultiplier or 1) ^ ownedCount))
end

local function getCurrentCountryStage()
	local currentStage = countryEvolutionStages[1]

	for _, stage in ipairs(countryEvolutionStages) do
		if countriesValue.Value >= stage.requiredCountries then
			currentStage = stage
		else
			break
		end
	end

	return currentStage
end

local function getNextCountryStage()
	for _, stage in ipairs(countryEvolutionStages) do
		if countriesValue.Value < stage.requiredCountries then
			return stage
		end
	end
end

local function getCountryStageProgress(currentStage, nextStage)
	if not nextStage then
		return 1
	end

	local previousRequirement = currentStage.requiredCountries
	local span = math.max(1, nextStage.requiredCountries - previousRequirement)
	local currentProgress = math.clamp(countriesValue.Value - previousRequirement, 0, span)

	return currentProgress / span
end

local function createCountryStageCard(index, stage)
	local stageCard = createGuiObject("Frame", "CountryStage_" .. index, countryScroll, {
		LayoutOrder = index,
		Size = UDim2.new(1, -4, 0, 82),
		BackgroundColor3 = Color3.fromRGB(92, 60, 36),
		BorderSizePixel = 0,
	})
	addCorner(stageCard, 18)
	local stroke = addStroke(stageCard, Color3.fromRGB(132, 94, 63), 1.6, 0.42)

	local accentBar = createGuiObject("Frame", "AccentBar", stageCard, {
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(0, 10, 1, 0),
		BackgroundColor3 = Color3.fromRGB(179, 132, 82),
		BorderSizePixel = 0,
	})
	addCorner(accentBar, 18)

	local stageName = createGuiObject("TextLabel", "StageName", stageCard, {
		Position = UDim2.fromOffset(18, 12),
		Size = UDim2.new(1, -138, 0, 24),
		BackgroundTransparency = 1,
		Font = Enum.Font.Fantasy,
		Text = stage.name,
		TextColor3 = Color3.fromRGB(255, 241, 214),
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Left,
	})

	local stageRequirement = createGuiObject("TextLabel", "StageRequirement", stageCard, {
		Position = UDim2.fromOffset(18, 36),
		Size = UDim2.new(1, -138, 0, 16),
		BackgroundTransparency = 1,
		Font = Enum.Font.Garamond,
		Text = string.format("Unlocks at %s countries", formatNumber(stage.requiredCountries)),
		TextColor3 = Color3.fromRGB(231, 211, 178),
		TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left,
	})

	local stageDescription = createGuiObject("TextLabel", "StageDescription", stageCard, {
		Position = UDim2.fromOffset(18, 54),
		Size = UDim2.new(1, -138, 0, 18),
		BackgroundTransparency = 1,
		Font = Enum.Font.Garamond,
		Text = stage.description,
		TextColor3 = Color3.fromRGB(214, 191, 155),
		TextSize = 14,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
	})

	local stageState = createGuiObject("Frame", "StageState", stageCard, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(92, 32),
		BackgroundColor3 = Color3.fromRGB(130, 90, 54),
		BorderSizePixel = 0,
	})
	addCorner(stageState, 16)

	local stageStateLabel = createGuiObject("TextLabel", "StageStateLabel", stageState, {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Font = Enum.Font.Fantasy,
		TextColor3 = Color3.fromRGB(255, 243, 223),
		TextSize = 15,
	})

	countryStageCards[index] = {
		card = stageCard,
		stroke = stroke,
		accentBar = accentBar,
		stageName = stageName,
		stageRequirement = stageRequirement,
		stageDescription = stageDescription,
		stageState = stageState,
		stageStateLabel = stageStateLabel,
		stage = stage,
	}
end

local function createUpgradeCard(index, item)
	local upgradeButton = createGuiObject("TextButton", "Upgrade_" .. item.id, shopScroll, {
		LayoutOrder = index,
		Size = UDim2.new(1, -4, 0, 106),
		BackgroundColor3 = Color3.fromRGB(89, 58, 36),
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
	})
	addCorner(upgradeButton, 20)
	local stroke = addStroke(upgradeButton, Color3.fromRGB(121, 84, 56), 2, 0.45)

	local glow = createGuiObject("Frame", "Glow", upgradeButton, {
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.new(1, -8, 1, -8),
		BackgroundColor3 = Color3.fromRGB(255, 225, 158),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 0,
	})
	addCorner(glow, 18)

	local accentBar = createGuiObject("Frame", "AccentBar", upgradeButton, {
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(0, 10, 1, 0),
		BackgroundColor3 = Color3.fromRGB(188, 138, 86),
		BorderSizePixel = 0,
	})
	addCorner(accentBar, 20)

	local bonusBubble = createGuiObject("Frame", "BonusBubble", upgradeButton, {
		Position = UDim2.fromOffset(18, 20),
		Size = UDim2.fromOffset(54, 54),
		BackgroundColor3 = Color3.fromRGB(152, 103, 58),
		BorderSizePixel = 0,
	})
	addCorner(bonusBubble, 999)
	addStroke(bonusBubble, Color3.fromRGB(255, 226, 172), 2, 0.42)

	local bonusLabel = createGuiObject("TextLabel", "BonusLabel", bonusBubble, {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Font = Enum.Font.Fantasy,
		Text = "+" .. item.bonus,
		TextColor3 = Color3.fromRGB(255, 243, 217),
		TextSize = 20,
	})

	local nameLabel = createGuiObject("TextLabel", "NameLabel", upgradeButton, {
		Position = UDim2.fromOffset(86, 14),
		Size = UDim2.new(1, -210, 0, 28),
		BackgroundTransparency = 1,
		Font = Enum.Font.Fantasy,
		Text = item.name,
		TextColor3 = Color3.fromRGB(255, 241, 214),
		TextSize = 24,
		TextXAlignment = Enum.TextXAlignment.Left,
	})

	local detailLabel = createGuiObject("TextLabel", "DetailLabel", upgradeButton, {
		Position = UDim2.fromOffset(86, 42),
		Size = UDim2.new(1, -214, 0, 40),
		BackgroundTransparency = 1,
		Font = Enum.Font.Garamond,
		Text = string.format(
			"%s Adds %s square miles and +%d population per click.",
			upgradeDescriptions[item.id] or "A stronger clicker upgrade for your growing country.",
			formatNumber(item.squareMiles or 0),
			item.bonus
		),
		TextColor3 = Color3.fromRGB(229, 207, 172),
		TextSize = 17,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
	})

	local pricePill = createGuiObject("Frame", "PricePill", upgradeButton, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 16),
		Size = UDim2.fromOffset(112, 30),
		BackgroundColor3 = Color3.fromRGB(138, 94, 54),
		BorderSizePixel = 0,
	})
	addCorner(pricePill, 14)

	local priceLabel = createGuiObject("TextLabel", "PriceLabel", pricePill, {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Font = Enum.Font.Garamond,
		Text = "",
		TextColor3 = Color3.fromRGB(255, 239, 212),
		TextSize = 16,
	})

	local statePill = createGuiObject("Frame", "StatePill", upgradeButton, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 52),
		Size = UDim2.fromOffset(112, 28),
		BackgroundColor3 = Color3.fromRGB(116, 80, 48),
		BorderSizePixel = 0,
	})
	addCorner(statePill, 14)

	local stateLabel = createGuiObject("TextLabel", "StateLabel", statePill, {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Font = Enum.Font.Fantasy,
		TextColor3 = Color3.fromRGB(255, 241, 214),
		TextSize = 16,
	})

	upgradeButton.MouseButton1Click:Connect(function()
		local purchaseWorked, success, message = pcall(function()
			return buyUpgradeFunction:InvokeServer(item.id)
		end)

		if not purchaseWorked then
			lastStatusMessage = "The upgrade request failed."
		elseif message and message ~= "" then
			lastStatusMessage = message
		elseif success then
			lastStatusMessage = "Upgrade purchased."
		else
			lastStatusMessage = "Upgrade failed."
		end

		updateShopDisplay()
	end)

	upgradeButtons[index] = {
		button = upgradeButton,
		glow = glow,
		accentBar = accentBar,
		stroke = stroke,
		bonusBubble = bonusBubble,
		bonusLabel = bonusLabel,
		nameLabel = nameLabel,
		detailLabel = detailLabel,
		pricePill = pricePill,
		priceLabel = priceLabel,
		statePill = statePill,
		stateLabel = stateLabel,
		item = item,
	}
end

for index, stage in ipairs(countryEvolutionStages) do
	createCountryStageCard(index, stage)
end

for index, item in ipairs(shopItems) do
	createUpgradeCard(index, item)
end

function playButtonBounce()
	buttonScale.Scale = 0.92
	clickButtonStroke.Thickness = 5

	local bounceTween = TweenService:Create(buttonScale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Scale = 1,
	})
	local strokeTween = TweenService:Create(clickButtonStroke, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Thickness = 3,
	})

	bounceTween:Play()
	strokeTween:Play()
end

function showFloatingGain()
	local popup = createGuiObject("TextLabel", "GainPopup", clickEffects, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, math.random(-60, 60), 0.52, math.random(-50, 30)),
		Size = UDim2.fromOffset(160, 40),
		BackgroundTransparency = 1,
		Font = Enum.Font.Fantasy,
		Text = "+" .. formatNumber(countryPerClickValue.Value),
		TextColor3 = Color3.fromRGB(255, 246, 217),
		TextStrokeColor3 = Color3.fromRGB(111, 66, 37),
		TextStrokeTransparency = 0.3,
		TextSize = 28,
		ZIndex = 8,
	})

	local popupTween = TweenService:Create(popup, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = popup.Position - UDim2.fromOffset(0, 55),
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	})

	popupTween:Play()
	Debris:AddItem(popup, 0.8)
end

function updateShopDisplay()
	local totalPurchases = 0

	for _, item in ipairs(shopItems) do
		totalPurchases += getUpgradeOwnedCount(item.id)
	end

	local currentCountryStage = getCurrentCountryStage()
	local nextCountryStage = getNextCountryStage()
	local countryStageProgress = getCountryStageProgress(currentCountryStage, nextCountryStage)

	totalValueLabel.Text = formatNumber(countryValue.Value)
	perClickValueLabel.Text = formatNumber(countriesValue.Value)
	squareMilesValueLabel.Text = formatNumber(economyValue.Value)

	heroCountryValue.Text = formatNumber(countryValue.Value)
	clickHeaderLabel.Text = currentCountryStage.name
	countryCurrentName.Text = currentCountryStage.name
	countryCurrentRequirement.Text = string.format(
		"%s countries active | %s sq mi",
		formatNumber(countriesValue.Value),
		formatNumber(squareMilesValue.Value)
	)
	countryCurrentDescription.Text = currentCountryStage.description
	statusLabel.Text = lastStatusMessage
	shopProgressLabel.Text = string.format("x%.2f", economyMultiplierValue.Value)

	if nextCountryStage then
		countryProgressLabel.Text = string.format(
			"Next: %s at %s countries",
			nextCountryStage.name,
			formatNumber(nextCountryStage.requiredCountries)
		)
		heroCountryCaption.Text = string.format(
			"%s Next form unlocks at %s countries.",
			currentCountryStage.description,
			formatNumber(nextCountryStage.requiredCountries)
		)
		clickButtonSubtext.Text = string.format(
			"%s | Next at %s countries",
			currentCountryStage.name,
			formatNumber(nextCountryStage.requiredCountries)
		)
	else
		countryProgressLabel.Text = "Max country form reached"
		heroCountryCaption.Text = currentCountryStage.description
		clickButtonSubtext.Text = currentCountryStage.name
	end

	countryProgressFill.Size = UDim2.new(countryStageProgress, 0, 1, 0)

	for _, stageCardData in ipairs(countryStageCards) do
		local stage = stageCardData.stage
		local isUnlocked = countriesValue.Value >= stage.requiredCountries
		local isCurrent = stage == currentCountryStage
		local isNext = stage == nextCountryStage

		stageCardData.card.BackgroundColor3 = isCurrent and Color3.fromRGB(156, 105, 62)
			or (isUnlocked and Color3.fromRGB(103, 78, 44) or Color3.fromRGB(79, 53, 34))
		stageCardData.stroke.Color = isCurrent and Color3.fromRGB(255, 225, 161)
			or (isUnlocked and Color3.fromRGB(180, 152, 96) or Color3.fromRGB(121, 84, 56))
		stageCardData.accentBar.BackgroundColor3 = isCurrent and Color3.fromRGB(255, 214, 123)
			or (isUnlocked and Color3.fromRGB(140, 182, 115) or Color3.fromRGB(165, 122, 77))
		stageCardData.stageState.BackgroundColor3 = isCurrent and Color3.fromRGB(239, 176, 88)
			or (isUnlocked and Color3.fromRGB(108, 150, 100) or Color3.fromRGB(127, 88, 55))
		stageCardData.stageStateLabel.Text = isCurrent and "CURRENT"
			or (isUnlocked and "UNLOCKED" or (isNext and "NEXT" or "LOCKED"))
	end

	for index, upgradeData in ipairs(upgradeButtons) do
		local button = upgradeData.button
		local glow = upgradeData.glow
		local accentBar = upgradeData.accentBar
		local stroke = upgradeData.stroke
		local bonusBubble = upgradeData.bonusBubble
		local pricePill = upgradeData.pricePill
		local priceLabel = upgradeData.priceLabel
		local statePill = upgradeData.statePill
		local stateLabel = upgradeData.stateLabel
		local item = upgradeData.item
		local ownedCount = getUpgradeOwnedCount(item.id)
		local currentPrice = getCurrentUpgradePrice(item)
		local affordable = countryValue.Value >= currentPrice

		priceLabel.Text = formatNumber(currentPrice) .. " pop"

		button.BackgroundColor3 = affordable and Color3.fromRGB(162, 105, 57) or Color3.fromRGB(107, 72, 45)
		glow.BackgroundTransparency = affordable and 0.76 or 0.92
		accentBar.BackgroundColor3 = affordable and Color3.fromRGB(255, 218, 148) or Color3.fromRGB(197, 150, 96)
		stroke.Color = affordable and Color3.fromRGB(255, 225, 163) or Color3.fromRGB(182, 141, 98)
		bonusBubble.BackgroundColor3 = ownedCount > 0 and Color3.fromRGB(110, 146, 99) or (affordable and Color3.fromRGB(213, 142, 78) or Color3.fromRGB(140, 95, 60))
		pricePill.BackgroundColor3 = affordable and Color3.fromRGB(202, 141, 76) or Color3.fromRGB(131, 91, 56)
		statePill.BackgroundColor3 = ownedCount > 0 and Color3.fromRGB(111, 152, 101) or (affordable and Color3.fromRGB(239, 178, 89) or Color3.fromRGB(145, 102, 60))
		priceLabel.TextColor3 = Color3.fromRGB(255, 245, 223)
		stateLabel.TextColor3 = Color3.fromRGB(255, 250, 232)
		stateLabel.Text = string.format("Owned %d", ownedCount)

		if not affordable then
			stateLabel.Text = string.format("Need More | %d", ownedCount)
		end
	end
end

local function applyResponsiveLayout()
	local width = rootFrame.AbsoluteSize.X
	local compactLayout = width < 1180

	headerFrame.Size = UDim2.new(1, 0, 0, compactLayout and 154 or 112)
	bodyFrame.Position = UDim2.fromOffset(0, compactLayout and 166 or 124)
	bodyFrame.Size = UDim2.new(1, 0, 1, compactLayout and -166 or -124)

	if compactLayout then
		countryPanel.Position = UDim2.fromOffset(0, 0)
		countryPanel.Size = UDim2.new(1, 0, 0.28, -8)
		clickPanel.Position = UDim2.new(0, 0, 0.28, 8)
		clickPanel.Size = UDim2.new(1, 0, 0.32, -8)
		shopPanel.Position = UDim2.new(0, 0, 0.6, 8)
		shopPanel.Size = UDim2.new(1, 0, 0.4, -8)

		titleLabel.Size = UDim2.new(1, 0, 0, 34)
		subtitleLabel.Size = UDim2.new(1, 0, 0, 38)
		statStrip.Position = UDim2.new(0, 0, 0, 82)
		statStrip.AnchorPoint = Vector2.new(0, 0)
		statStrip.Size = UDim2.new(1, 0, 0, 42)
	else
		countryPanel.Position = UDim2.fromOffset(0, 0)
		countryPanel.Size = UDim2.new(0.25, -10, 1, 0)
		clickPanel.Position = UDim2.new(0.25, 10, 0, 0)
		clickPanel.Size = UDim2.new(0.32, -10, 1, 0)
		shopPanel.Position = UDim2.new(0.57, 10, 0, 0)
		shopPanel.Size = UDim2.new(0.43, -10, 1, 0)

		titleLabel.Size = UDim2.new(0.48, 0, 0, 36)
		subtitleLabel.Size = UDim2.new(0.48, 0, 0, 40)
		statStrip.Position = UDim2.new(1, 0, 0, 0)
		statStrip.AnchorPoint = Vector2.new(1, 0)
		statStrip.Size = UDim2.new(0.47, 0, 1, 0)
	end
end

clickButton.MouseButton1Click:Connect(function()
	playButtonBounce()
	showFloatingGain()
	clickCountryEvent:FireServer()
end)

clickButton.MouseEnter:Connect(function()
	TweenService:Create(clickButton, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundColor3 = Color3.fromRGB(210, 61, 61),
	}):Play()
end)

clickButton.MouseLeave:Connect(function()
	TweenService:Create(clickButton, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundColor3 = Color3.fromRGB(187, 42, 42),
	}):Play()
end)

countryValue.Changed:Connect(updateShopDisplay)
countriesValue.Changed:Connect(updateShopDisplay)
economyValue.Changed:Connect(updateShopDisplay)
squareMilesValue.Changed:Connect(updateShopDisplay)
countryPerClickValue.Changed:Connect(updateShopDisplay)
economyMultiplierValue.Changed:Connect(updateShopDisplay)
rootFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(applyResponsiveLayout)

for _, item in ipairs(shopItems) do
	local countValue = waitForRequiredChild(upgradeCountsFolder, item.id)
	countValue.Changed:Connect(updateShopDisplay)
end

applyResponsiveLayout()
updateShopDisplay()
