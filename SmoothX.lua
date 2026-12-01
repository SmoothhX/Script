-- Luau | SmoothX_AutoWrite_AutoPlayWalk_LightReady.lua | Roblox client | Name Them All (PlaceId 99066225512279)
-- Uses visible game UI. Optional persistence and teleport re-execution require executor file/queue APIs.

local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local PathfindingService = game:GetService("PathfindingService")
local Stats = game:GetService("Stats")
local HttpService = game:GetService("HttpService")

local CONFIG_FILE = "SmoothX_NameThemAll_config.json"
local CATEGORY_FILE = "SmoothX_NameThemAll_categories.json"
local SCRIPT_FILE = "SmoothX_AutoWrite_AutoPlayWalk_LightReady.lua"

local GAME_PLACE_ID = 99066225512279
local player = Players.LocalPlayer
if not player then
    warn("[SmoothX] LocalPlayer not available.")
    return
end

if game.PlaceId ~= GAME_PLACE_ID then
    warn("[SmoothX] Wrong game. Open Name Them All before running this script.")
    return
end

local gui_parent = CoreGui
pcall(function()
    if typeof(gethui) == "function" then
        gui_parent = gethui()
    end
end)

pcall(function()
    local old = gui_parent:FindFirstChild("SmoothX_UI")
    if old then
        old:Destroy()
    end
end)

local COLORS = {
    background = Color3.fromRGB(35, 36, 36),
    panel = Color3.fromRGB(42, 44, 44),
    panel2 = Color3.fromRGB(49, 52, 52),
    accent = Color3.fromRGB(0, 195, 240),
    accent2 = Color3.fromRGB(0, 150, 195),
    text = Color3.fromRGB(235, 238, 238),
    muted = Color3.fromRGB(165, 172, 174),
    green = Color3.fromRGB(35, 190, 120),
    red = Color3.fromRGB(190, 75, 75)
}

local function create(class_name, properties, parent)
    local object = Instance.new(class_name)
    for property, value in pairs(properties or {}) do
        object[property] = value
    end
    object.Parent = parent
    return object
end

local function corner(parent, radius)
    return create("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end

local function stroke(parent, color, thickness, transparency)
    return create("UIStroke", {
        Color = color,
        Thickness = thickness or 1,
        Transparency = transparency or 0
    }, parent)
end

local function make_label(parent, text, position, size, text_size, color, alignment)
    return create("TextLabel", {
        BackgroundTransparency = 1,
        Position = position,
        Size = size,
        Font = Enum.Font.Gotham,
        Text = text,
        TextSize = text_size,
        TextColor3 = color or COLORS.text,
        TextXAlignment = alignment or Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextWrapped = true
    }, parent)
end

local function normalize(value)
    if type(value) ~= "string" then
        return ""
    end
    value = value:gsub("\r", " "):gsub("\n", " "):gsub("%s+", " ")
    value = value:gsub("^%s+", ""):gsub("%s+$", "")
    return value
end

local function key_of(value)
    return string.lower(normalize(value))
end

-- Curated starter dictionary. The game may reject entries not present in its current answer set.
local WORD_BANK = {
    ["boys' names"] = {"Aarav", "Aaron", "Adrian", "Alexander", "Benjamin", "Caleb", "Daniel", "Dylan", "Ethan", "Gabriel", "Henry", "Isaac", "Jacob", "Julian", "Liam", "Lucas", "Mateo", "Nathan", "Noah", "Oliver", "Sebastian", "Theodore", "Xavier", "Zachary"},
    ["girls' names"] = {"Amelia", "Ava", "Charlotte", "Chloe", "Eleanor", "Elena", "Ella", "Emma", "Grace", "Hannah", "Isabella", "Layla", "Lily", "Lucy", "Maya", "Mia", "Naomi", "Nora", "Olivia", "Sofia", "Zara"},
    ["countries"] = {"Albania", "Algeria", "Argentina", "Australia", "Austria", "Bangladesh", "Belgium", "Bhutan", "Bolivia", "Botswana", "Brazil", "Brunei", "Cambodia", "Canada", "Chile", "Colombia", "Croatia", "Denmark", "Egypt", "Estonia", "Fiji", "Finland", "France", "Germany", "Ghana", "Greece", "Hungary", "Iceland", "India", "Indonesia", "Ireland", "Italy", "Jamaica", "Japan", "Kenya", "Laos", "Latvia", "Malaysia", "Maldives", "Mexico", "Mongolia", "Morocco", "Nepal", "Netherlands", "New Zealand", "Nigeria", "Norway", "Pakistan", "Peru", "Philippines", "Poland", "Portugal", "Qatar", "Romania", "Singapore", "South Africa", "South Korea", "Spain", "Sweden", "Switzerland", "Thailand", "Turkey", "Ukraine", "Vietnam"},
    ["emotions"] = {"Admiration", "Anger", "Anxiety", "Boredom", "Calm", "Confusion", "Curiosity", "Disgust", "Embarrassment", "Excitement", "Fear", "Frustration", "Gratitude", "Happiness", "Jealousy", "Loneliness", "Pride", "Sadness", "Surprise"},
    ["fruits and vegetables"] = {"Apple", "Apricot", "Avocado", "Banana", "Blueberry", "Broccoli", "Cabbage", "Carrot", "Celery", "Cherry", "Coconut", "Cucumber", "Dragon fruit", "Eggplant", "Grape", "Guava", "Kiwi", "Lemon", "Lettuce", "Mango", "Onion", "Orange", "Papaya", "Peach", "Pear", "Pineapple", "Pumpkin", "Spinach", "Strawberry", "Tomato", "Watermelon"},
    ["furniture"] = {"Armchair", "Bed", "Bench", "Bookshelf", "Cabinet", "Coffee table", "Couch", "Cupboard", "Desk", "Dresser", "Footstool", "Hammock", "Mattress", "Nightstand", "Ottoman", "Recliner", "Rocking chair", "Sofa", "Stool", "Wardrobe"},
    ["gems, rocks and metals"] = {"Amethyst", "Aquamarine", "Bronze", "Copper", "Diamond", "Emerald", "Garnet", "Gold", "Granite", "Iron", "Jade", "Limestone", "Marble", "Obsidian", "Opal", "Pearl", "Platinum", "Quartz", "Ruby", "Sapphire", "Silver", "Titanium", "Topaz"},
    ["holidays and celebrations"] = {"Birthday", "Christmas", "Diwali", "Easter", "Eid al-Fitr", "Eid al-Adha", "Halloween", "Hanukkah", "Independence Day", "Lunar New Year", "Mardi Gras", "New Year's Eve", "Oktoberfest", "Passover", "St Patrick's Day", "Thanksgiving", "Valentine's Day", "Wedding", "Wesak Day"},
    ["indoor activities"] = {"Baking", "Board games", "Building models", "Cooking", "Crafting", "Dancing", "Drawing", "Knitting", "Listening to music", "Meditation", "Painting", "Puzzles", "Reading", "Singing", "Sudoku", "Video games", "Watching movies", "Writing", "Yoga"},
    ["insects and bugs"] = {"Ant", "Aphid", "Bee", "Beetle", "Butterfly", "Caterpillar", "Centipede", "Cockroach", "Cricket", "Dragonfly", "Earwig", "Firefly", "Flea", "Fly", "Grasshopper", "Ladybug", "Locust", "Mantis", "Mosquito", "Moth", "Scorpion", "Spider", "Termite", "Wasp"},
    ["languages"] = {"Arabic", "Bengali", "Cantonese", "Dutch", "English", "French", "German", "Greek", "Hebrew", "Hindi", "Indonesian", "Italian", "Japanese", "Korean", "Malay", "Mandarin", "Persian", "Portuguese", "Russian", "Spanish", "Swahili", "Tamil", "Thai", "Turkish", "Vietnamese"},
    ["musical instruments"] = {"Accordion", "Banjo", "Bass guitar", "Cello", "Clarinet", "Drums", "Flute", "French horn", "Guitar", "Harp", "Harmonica", "Keyboard", "Oboe", "Organ", "Piano", "Saxophone", "Tambourine", "Trombone", "Trumpet", "Ukulele", "Viola", "Violin", "Xylophone"},
    ["reptiles"] = {"Anaconda", "Alligator", "Boa constrictor", "Chameleon", "Cobra", "Gecko", "Iguana", "Komodo dragon", "Leatherback turtle", "Lizard", "Monitor lizard", "Python", "Rattlesnake", "Sea snake", "Skink", "Tortoise", "Turtle", "Viper"},
    ["things at a beach"] = {"Beach ball", "Beach towel", "Bucket", "Driftwood", "Flip-flops", "Lifeguard stand", "Lighthouse", "Ocean", "Pebble", "Pier", "Sand", "Sandcastle", "Seashell", "Shovel", "Snorkel", "Starfish", "Sunglasses", "Surfboard", "Swimsuit", "Umbrella"},
    ["things bigger than a car"] = {"Airplane", "Apartment building", "Blue whale", "Bus", "Cargo ship", "Crane", "Elephant", "Ferris wheel", "Football stadium", "Giraffe", "Helicopter", "House", "Locomotive", "Oil tanker", "Rocket", "School bus", "Tractor", "Train", "Truck", "Statue of Liberty"},
    ["things in a backpack"] = {"Book", "Calculator", "Charger", "Clipboard", "Compass", "Earbuds", "Folder", "Laptop", "Lunchbox", "Map", "Notebook", "Pen", "Pencil", "Phone", "Ruler", "Snacks", "Sunglasses", "Tablet", "Textbook", "Water bottle"},
    ["things in a bedroom"] = {"Alarm clock", "Bed", "Blanket", "Bookshelf", "Curtains", "Dresser", "Lamp", "Mattress", "Mirror", "Nightstand", "Pillow", "Quilt", "Rug", "Sheets", "Teddy bear", "Wardrobe", "Window", "枕"},
    ["things in a garden"] = {"Birdbath", "Compost bin", "Fence", "Flower pot", "Fountain", "Garden hose", "Gloves", "Hedge", "Hoe", "Lawn mower", "Plant", "Rake", "Rose bush", "Seed packet", "Shovel", "Sprinkler", "Tree", "Trowel", "Watering can", "Wheelbarrow"},
    ["things made of wood"] = {"Bookshelf", "Cabinet", "Chopsticks", "Cutting board", "Door", "Drumstick", "Floorboard", "Guitar", "Ladder", "Pencil", "Picture frame", "Popsicle stick", "Ruler", "Table", "Toothpick", "Toy boat", "Wooden spoon", "Workbench"},
    ["things that are soft"] = {"Blanket", "Cotton", "Cushion", "Down pillow", "Foam", "Fur", "Marshmallow", "Memory foam", "Mittens", "Plush toy", "Pompom", "Pillow", "Silk", "Sponge", "Teddy bear", "Velvet", "Wool"},
    ["types of fish"] = {"Anchovy", "Angelfish", "Barracuda", "Betta", "Catfish", "Clownfish", "Cod", "Eel", "Flounder", "Goldfish", "Guppy", "Haddock", "Halibut", "Herring", "Lionfish", "Mackerel", "Marlin", "Pufferfish", "Salmon", "Sardine", "Seahorse", "Snapper", "Swordfish", "Tuna", "Trout"},
    ["video game characters"] = {"Agent 47", "Aloy", "Bowser", "Crash Bandicoot", "Kirby", "Link", "Lara Croft", "Luigi", "Mario", "Master Chief", "Mega Man", "Pac-Man", "Pikachu", "Princess Peach", "Samus", "Sonic", "Steve", "Yoshi", "Zelda"},
    ["weather and disasters"] = {"Avalanche", "Blizzard", "Cyclone", "Drought", "Earthquake", "Flood", "Fog", "Hailstorm", "Heatwave", "Hurricane", "Lightning", "Monsoon", "Rainstorm", "Sandstorm", "Snowstorm", "Thunderstorm", "Tornado", "Tsunami", "Typhoon", "Volcanic eruption", "Wildfire"},
    ["things at an airport"] = {"Air traffic controller", "Baggage carousel", "Boarding pass", "Check-in desk", "Customs", "Departure board", "Duty-free shop", "Gates", "Hangar", "Luggage", "Passport", "Pilot", "Runway", "Security scanner", "Suitcase", "Terminal", "Ticket counter", "X-ray machine"},
    ["animals"] = {"Aardvark", "Alpaca", "Bear", "Camel", "Cheetah", "Dolphin", "Elephant", "Fox", "Giraffe", "Hedgehog", "Kangaroo", "Koala", "Leopard", "Meerkat", "Octopus", "Panda", "Penguin", "Rhinoceros", "Sloth", "Tiger", "Walrus", "Zebra"},
    ["airport items"] = {"Boarding pass", "Carry-on bag", "Passport", "Suitcase", "Ticket", "Travel pillow", "Luggage tag", "Headphones", "Neck pillow", "Travel adapter", "Trolley", "Water bottle"},
    ["body parts"] = {"Ankle", "Artery", "Back", "Brain", "Cheek", "Chin", "Elbow", "Eyebrow", "Fingernail", "Forearm", "Heart", "Heel", "Kidney", "Knee", "Liver", "Lung", "Shoulder", "Thumb", "Wrist"},
    ["capital cities"] = {"Amsterdam", "Ankara", "Athens", "Bangkok", "Beijing", "Berlin", "Brasilia", "Canberra", "Cairo", "Hanoi", "Helsinki", "Jakarta", "Kuala Lumpur", "Lisbon", "London", "Madrid", "Manila", "Mexico City", "Ottawa", "Paris", "Rome", "Seoul", "Singapore", "Tokyo", "Wellington"},
    ["cartoons"] = {"Adventure Time", "Avatar: The Last Airbender", "Bluey", "Garfield", "Gravity Falls", "Masha and the Bear", "Peppa Pig", "Phineas and Ferb", "Scooby-Doo", "SpongeBob SquarePants", "Steven Universe", "The Amazing World of Gumball", "The Simpsons", "Tom and Jerry"},
    ["colours"] = {"Amber", "Aqua", "Beige", "Black", "Blue", "Bronze", "Coral", "Crimson", "Cyan", "Gold", "Gray", "Green", "Indigo", "Ivory", "Lavender", "Magenta", "Maroon", "Navy", "Olive", "Orange", "Pink", "Purple", "Red", "Silver", "Teal", "Turquoise", "Violet", "White", "Yellow"},
    ["desserts"] = {"Apple pie", "Baklava", "Brownie", "Cheesecake", "Churros", "Cookie", "Crème brûlée", "Cupcake", "Donut", "Ice cream", "Mochi", "Pavlova", "Pudding", "Tiramisu", "Waffle"},
    ["gaming"] = {"Arcade", "Battle royale", "Board game", "Chess", "Console", "Controller", "Esports", "Gamepad", "Joystick", "LAN party", "Minecraft", "Nintendo", "PlayStation", "Roblox", "Speedrun", "Xbox"},
    ["green things"] = {"Avocado", "Broccoli", "Cucumber", "Emerald", "Frog", "Grass", "Jade", "Kiwi", "Lime", "Lizard", "Moss", "Olive", "Peas", "Spinach", "Turtle"},
    ["hospital items"] = {"Bandage", "Blood pressure cuff", "Crutch", "Defibrillator", "Gauze", "IV bag", "Medical mask", "Medicine cup", "Oxygen tank", "Scalpel", "Stethoscope", "Syringe", "Thermometer", "Wheelchair"},
    ["outdoor activities / outdoor sports"] = {"Archery", "Badminton", "Camping", "Cycling", "Fishing", "Golf", "Hiking", "Kayaking", "Mountain biking", "Rock climbing", "Running", "Skateboarding", "Skiing", "Surfing", "Swimming", "Tennis"},
    ["professions"] = {"Architect", "Baker", "Carpenter", "Chef", "Dentist", "Doctor", "Electrician", "Engineer", "Farmer", "Firefighter", "Journalist", "Lawyer", "Nurse", "Pilot", "Police officer", "Teacher", "Veterinarian"},
    ["snacks"] = {"Apple chips", "Cashews", "Chips", "Chocolate bar", "Crackers", "Granola bar", "Popcorn", "Pretzels", "Rice crackers", "Trail mix"},
    ["sports"] = {"Archery", "Badminton", "Basketball", "Cricket", "Cycling", "Football", "Golf", "Hockey", "Rugby", "Swimming", "Table tennis", "Tennis", "Volleyball"},
    ["vehicles"] = {"Airplane", "Ambulance", "Bicycle", "Boat", "Bus", "Car", "Ferry", "Helicopter", "Motorcycle", "Pickup truck", "Scooter", "Submarine", "Taxi", "Tractor", "Train", "Tram", "Truck"}
}

-- Canonical matching tolerates punctuation, apostrophes, line breaks and common label variants.
local function category_key(value)
    local normalized = key_of(value)
    normalized = normalized:gsub("’", "'"):gsub("‘", "'")
    normalized = normalized:gsub("–", " "):gsub("—", " ")
    normalized = normalized:gsub("&", " and ")
    normalized = normalized:gsub("[%p]", " ")
    normalized = normalized:gsub("%s+", " ")
    normalized = normalize(normalized):lower()
    normalized = normalized:gsub("^category%s+", "")
    normalized = normalized:gsub("%s+round%s+%d+$", "")
    return normalized
end

local WORD_BANK_INDEX = {}
for category_name, words in pairs(WORD_BANK) do
    WORD_BANK_INDEX[category_key(category_name)] = words
end

local CATEGORY_ALIASES = {
    ["boy names"] = "boys names",
    ["boys name"] = "boys names",
    ["girl names"] = "girls names",
    ["girls name"] = "girls names",
    ["color"] = "colours",
    ["colors"] = "colours",
    ["green thing"] = "green things",
    ["vehicle"] = "vehicles"
}

local state = {
    auto_write = false,
    auto_write_fast = false,
    auto_play = false,
    auto_ready = false,
    show_fps_ping = true,
    auto_rejoin = false,
    auto_reexecute = false
}

local alive = true
local current_category = nil
local pending_category = nil
local pending_count = 0
local latest_detected_word = "-"
local latest_written_word = "-"
local detected_categories = {}
local detected_category_records = {}
local used_words = {}
local word_index = {}
local config_status = "Not loaded"
local category_export_status = "Waiting for detected categories"
local rejoin_status = "Disabled"
local last_rejoin_attempt = 0
local reexecute_queued = false
local category_data_dirty = false
local last_category_export = 0
local ready_round_marker = ""
local ready_round_generation = 0
local last_action = "Waiting for game UI scan."
local answer_box_status = "Not found"
local ready_status = "Disabled"
local bot_status = "Idle"
local bot_target_name = "-"
local bot_round_generation = -1
local bot_round_category = ""
local bot_invite_signature = ""
local fps_value = 0
local ping_value = "--"
local fps_frame_count = 0
local fps_elapsed = 0
local category_object_text = setmetatable({}, { __mode = "k" })
local ready_clicked = setmetatable({}, { __mode = "k" })
local activated_bot_controls = setmetatable({}, { __mode = "k" })
local performance_connection

local function utc_timestamp()
    return os.date("!%Y-%m-%dT%H:%M:%SZ")
end

local function executor_read_file(path)
    if type(readfile) ~= "function" then
        return nil, "readfile() is unavailable"
    end
    local ok, value = pcall(readfile, path)
    if not ok then
        return nil, tostring(value)
    end
    return value
end

local function executor_write_file(path, content)
    if type(writefile) ~= "function" then
        return false, "writefile() is unavailable in this executor"
    end
    local ok, err = pcall(writefile, path, content)
    return ok, ok and "saved" or tostring(err)
end

local function save_config()
    local payload = {
        schema_version = 1,
        game = "Name Them All",
        place_id = GAME_PLACE_ID,
        updated_at_utc = utc_timestamp(),
        settings = {
            auto_write = state.auto_write,
            auto_write_fast = state.auto_write_fast,
            auto_play = state.auto_play,
            auto_ready = state.auto_ready,
            show_fps_ping = state.show_fps_ping,
            auto_rejoin = state.auto_rejoin,
            auto_reexecute = state.auto_reexecute
        },
        word_index = word_index,
        used_words = used_words
    }
    local ok_encode, encoded = pcall(function()
        return HttpService:JSONEncode(payload)
    end)
    if not ok_encode then
        config_status = "JSON encode failed: " .. tostring(encoded)
        return false
    end
    local ok_write, message = executor_write_file(CONFIG_FILE, encoded)
    config_status = ok_write and ("Saved: " .. CONFIG_FILE) or ("Save failed: " .. message)
    return ok_write
end

local function load_config()
    local content, read_error = executor_read_file(CONFIG_FILE)
    if not content then
        config_status = read_error == "readfile() is unavailable"
            and "Executor has no readfile()" or "No saved config; using defaults"
        return false
    end
    local ok_decode, payload = pcall(function()
        return HttpService:JSONDecode(content)
    end)
    if not ok_decode or type(payload) ~= "table" or type(payload.settings) ~= "table" then
        config_status = "Config invalid; using defaults"
        return false
    end
    for key, value in pairs(payload.settings) do
        if state[key] ~= nil and type(value) == "boolean" then
            state[key] = value
        end
    end
    if type(payload.word_index) == "table" then
        local migrated = {}
        for saved_category, value in pairs(payload.word_index) do
            local normalized = category_key(saved_category)
            normalized = CATEGORY_ALIASES[normalized] or normalized
            migrated[normalized] = value
        end
        word_index = migrated
    end
    if type(payload.used_words) == "table" then
        local migrated = {}
        for saved_category, words in pairs(payload.used_words) do
            local normalized = category_key(saved_category)
            normalized = CATEGORY_ALIASES[normalized] or normalized
            migrated[normalized] = words
        end
        used_words = migrated
    end
    config_status = "Loaded: " .. CONFIG_FILE
    return true
end

load_config()

local function save_detected_categories()
    local rows = {}
    for _, record in pairs(detected_category_records) do
        table.insert(rows, {
            name = record.name,
            first_seen_utc = record.first_seen_utc,
            last_seen_utc = record.last_seen_utc,
            observation_count = record.observation_count,
            source = record.source
        })
    end
    table.sort(rows, function(a, b)
        return string.lower(a.name) < string.lower(b.name)
    end)
    local payload = {
        schema_version = 1,
        game = "Name Them All",
        place_id = GAME_PLACE_ID,
        collection_method = "Visible CategoryBillboard UI scan",
        updated_at_utc = utc_timestamp(),
        current_category = current_category,
        latest_detected_word = latest_detected_word,
        unique_category_count = #rows,
        categories = rows
    }
    local ok_encode, encoded = pcall(function()
        return HttpService:JSONEncode(payload)
    end)
    if not ok_encode then
        category_export_status = "JSON encode failed: " .. tostring(encoded)
        return false
    end
    local ok_write, message = executor_write_file(CATEGORY_FILE, encoded)
    category_export_status = ok_write and ("Saved " .. tostring(#rows) .. " categories to " .. CATEGORY_FILE)
        or ("Export failed: " .. message)
    last_category_export = os.clock()
    category_data_dirty = not ok_write
    return ok_write
end

local function record_detected_category(category, source)
    local key = key_of(category)
    if key == "" then return end
    detected_categories[key] = category
    local record = detected_category_records[key]
    local is_new = record == nil
    if not record then
        record = {
            name = category,
            first_seen_utc = utc_timestamp(),
            observation_count = 0,
            source = source or "runtime_ui"
        }
        detected_category_records[key] = record
    end
    record.observation_count = record.observation_count + 1
    record.last_seen_utc = utc_timestamp()
    category_data_dirty = true
    if last_category_export == 0 or os.clock() - last_category_export >= 8 then
        save_detected_categories()
    end
end

-- UI construction.
local screen = create("ScreenGui", {
    Name = "SmoothX_UI",
    IgnoreGuiInset = true,
    ResetOnSpawn = false,
    DisplayOrder = 999999,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling
}, gui_parent)

local floating_performance = create("Frame", {
    Name = "FloatingFpsPing",
    AnchorPoint = Vector2.new(0.5, 0),
    Position = UDim2.new(0.5, 0, 0, 10),
    Size = UDim2.fromOffset(190, 38),
    BackgroundColor3 = COLORS.panel,
    BackgroundTransparency = 0.04,
    BorderSizePixel = 0,
    Active = true,
    Draggable = false,
    ZIndex = 50
}, screen)
corner(floating_performance, 9)
stroke(floating_performance, COLORS.accent, 1, 0.25)
local performance_status = create("TextLabel", {
    Name = "PerformanceText",
    Position = UDim2.fromOffset(10, 0),
    Size = UDim2.new(1, -20, 1, 0),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    Text = "FPS: --   |   Ping: --",
    TextSize = 12,
    TextColor3 = COLORS.text,
    TextXAlignment = Enum.TextXAlignment.Center,
    TextYAlignment = Enum.TextYAlignment.Center,
    ZIndex = 51
}, floating_performance)

local fps_dragging = false
local fps_drag_start = nil
local fps_panel_start = nil
floating_performance.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        fps_dragging = true
        fps_drag_start = input.Position
        fps_panel_start = floating_performance.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                fps_dragging = false
            end
        end)
    end
end)

local camera = Workspace.CurrentCamera
local viewport_connection
local camera_connection
local input_changed_connection
local ui_scale = create("UIScale", { Scale = 1 }, screen)

local function update_scale()
    camera = Workspace.CurrentCamera
    if camera then
        local viewport = camera.ViewportSize
        ui_scale.Scale = math.max(0.55, math.min(1,
            (viewport.X - 20) / 650,
            (viewport.Y - 20) / 480
        ))
    end
end

update_scale()
if camera then
    viewport_connection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(update_scale)
end
camera_connection = Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    if viewport_connection then
        viewport_connection:Disconnect()
        viewport_connection = nil
    end
    camera = Workspace.CurrentCamera
    if camera then
        viewport_connection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(update_scale)
    end
    update_scale()
end)

local function read_ping()
    local ok, value = pcall(function()
        local network = Stats:FindFirstChild("Network")
        local server_stats = network and network:FindFirstChild("ServerStatsItem")
        local data_ping = server_stats and server_stats:FindFirstChild("Data Ping")
        if not data_ping then return nil end
        local numeric = data_ping:GetValue()
        if type(numeric) == "number" and numeric >= 0 then
            return string.format("%d ms", math.floor(numeric + 0.5))
        end
        local text = data_ping:GetValueString()
        return text ~= "" and text or nil
    end)
    return ok and value or nil
end

performance_connection = RunService.RenderStepped:Connect(function(delta_time)
    fps_frame_count = fps_frame_count + 1
    fps_elapsed = fps_elapsed + delta_time
    if fps_elapsed >= 1 then
        fps_value = math.floor((fps_frame_count / math.max(fps_elapsed, 0.001)) + 0.5)
        fps_frame_count = 0
        fps_elapsed = 0
        ping_value = read_ping() or "Unavailable"
    end
end)

local window = create("Frame", {
    Name = "MainWindow",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.54),
    Size = UDim2.fromOffset(650, 480),
    BackgroundColor3 = COLORS.background,
    BackgroundTransparency = 0.05,
    BorderSizePixel = 0,
    Active = true
}, screen)
corner(window, 12)
stroke(window, Color3.fromRGB(90, 91, 91), 1, 0.68)

local title_bar = create("Frame", {
    Name = "TitleBar",
    Size = UDim2.new(1, 0, 0, 48),
    BackgroundColor3 = Color3.fromRGB(39, 40, 40),
    BackgroundTransparency = 0.03,
    BorderSizePixel = 0,
    Active = true
}, window)
corner(title_bar, 12)

create("Frame", {
    Position = UDim2.new(0, 0, 1, -2),
    Size = UDim2.new(1, 0, 0, 2),
    BackgroundColor3 = COLORS.accent,
    BackgroundTransparency = 0.7,
    BorderSizePixel = 0
}, title_bar)

make_label(title_bar, "SmoothX [Premium] True V1 - Name Them All", UDim2.fromOffset(17, 0), UDim2.new(1, -145, 1, 0), 13, Color3.fromRGB(200, 205, 205))

local minimize = create("TextButton", {
    Name = "Minimize", Position = UDim2.new(1, -104, 0, 0), Size = UDim2.fromOffset(36, 46),
    BackgroundTransparency = 1, Text = "−", Font = Enum.Font.GothamMedium, TextSize = 20,
    TextColor3 = Color3.fromRGB(190, 190, 190), AutoButtonColor = false
}, title_bar)
local maximize = create("TextButton", {
    Name = "Maximize", Position = UDim2.new(1, -68, 0, 0), Size = UDim2.fromOffset(36, 46),
    BackgroundTransparency = 1, Text = "□", Font = Enum.Font.Gotham, TextSize = 15,
    TextColor3 = Color3.fromRGB(170, 170, 170), AutoButtonColor = false
}, title_bar)
local close_button = create("TextButton", {
    Name = "Close", Position = UDim2.new(1, -32, 0, 0), Size = UDim2.fromOffset(32, 46),
    BackgroundTransparency = 1, Text = "×", Font = Enum.Font.Gotham, TextSize = 20,
    TextColor3 = Color3.fromRGB(185, 185, 185), AutoButtonColor = false
}, title_bar)

local body = create("Frame", {
    Name = "Body", Position = UDim2.fromOffset(0, 48), Size = UDim2.new(1, 0, 1, -48),
    BackgroundTransparency = 1, BorderSizePixel = 0
}, window)

local navigation = {"Main", "Auto Write", "Auto Play", "Auto Ready", "Word Bank", "Settings"}
local sidebar = create("ScrollingFrame", {
    Name = "Sidebar", Position = UDim2.fromOffset(0, 0), Size = UDim2.new(0, 164, 1, 0),
    BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
    ScrollBarThickness = 3, ScrollBarImageColor3 = COLORS.accent
}, body)
create("UIPadding", {
    PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 12),
    PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 7)
}, sidebar)
create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, sidebar)

create("Frame", {
    Name = "PaneDivider", Position = UDim2.fromOffset(164, 8), Size = UDim2.new(0, 1, 1, -16),
    BackgroundColor3 = COLORS.accent, BackgroundTransparency = 0.48, BorderSizePixel = 0, ZIndex = 3
}, body)

local content_title = make_label(body, "Main", UDim2.new(0, 170, 0, 3), UDim2.new(1, -180, 0, 43), 24, COLORS.text, Enum.TextXAlignment.Center)
content_title.Font = Enum.Font.GothamBold
create("Frame", {
    Name = "ContentHeaderDivider", Position = UDim2.new(0, 178, 0, 49), Size = UDim2.new(1, -194, 0, 1),
    BackgroundColor3 = COLORS.accent, BackgroundTransparency = 0.62, BorderSizePixel = 0
}, body)

local nav_rows = {}
local selected_navigation_index = 1
for index, item in ipairs(navigation) do
    local button = create("TextButton", {
        Name = "NavigationItem_" .. index, Size = UDim2.new(1, 0, 0, 36),
        BackgroundColor3 = COLORS.panel2, BackgroundTransparency = index == 1 and 0.1 or 1,
        BorderSizePixel = 0, Text = "", AutoButtonColor = false, LayoutOrder = index
    }, sidebar)
    corner(button, 7)
    local selection_bar = create("Frame", {
        Name = "SelectionBar", Position = UDim2.fromOffset(0, 8), Size = UDim2.fromOffset(4, 20),
        BackgroundColor3 = COLORS.accent, BorderSizePixel = 0, Visible = index == 1
    }, button)
    corner(selection_bar, 3)
    local label = make_label(button, item, UDim2.fromOffset(16, 0), UDim2.new(1, -20, 1, 0), 13,
        index == 1 and COLORS.accent or Color3.fromRGB(207, 209, 209))
    nav_rows[index] = { button = button, selection_bar = selection_bar, label = label }
end

local pages = {}
local function make_page(name)
    local page = create("ScrollingFrame", {
        Name = "Page_" .. name:gsub("%s+", ""), Position = UDim2.new(0, 174, 0, 56),
        Size = UDim2.new(1, -188, 1, -66), BackgroundTransparency = 1,
        BorderSizePixel = 0, CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
        ScrollBarThickness = 3, ScrollBarImageColor3 = COLORS.accent,
        Visible = false
    }, body)
    create("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 12), PaddingRight = UDim.new(0, 8) }, page)
    create("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, page)
    pages[name] = page
    return page
end

local function page_label(parent, text, height, text_size, color)
    return create("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, height or 38),
        Font = Enum.Font.Gotham,
        Text = text,
        TextSize = text_size or 13,
        TextColor3 = color or COLORS.muted,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = true,
        AutomaticSize = Enum.AutomaticSize.Y
    }, parent)
end

local function status_card(parent, initial_text, height)
    local card = create("Frame", {
        Size = UDim2.new(1, -5, 0, height or 116),
        BackgroundColor3 = COLORS.panel,
        BorderSizePixel = 0
    }, parent)
    corner(card, 8)
    stroke(card, Color3.fromRGB(82, 90, 92), 1, 0.75)
    local label = create("TextLabel", {
        Position = UDim2.fromOffset(13, 9), Size = UDim2.new(1, -26, 1, -18),
        BackgroundTransparency = 1, Font = Enum.Font.Gotham,
        Text = initial_text, TextSize = 13, TextColor3 = COLORS.text,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = true
    }, card)
    return card, label
end

local toggle_controls = {}
local function add_toggle(parent, key, title, description)
    local row = create("Frame", {
        Size = UDim2.new(1, -5, 0, 72), BackgroundColor3 = COLORS.panel,
        BorderSizePixel = 0
    }, parent)
    corner(row, 8)
    stroke(row, Color3.fromRGB(82, 90, 92), 1, 0.78)
    make_label(row, title, UDim2.fromOffset(13, 8), UDim2.new(1, -112, 0, 22), 14, COLORS.text)
    make_label(row, description, UDim2.fromOffset(13, 32), UDim2.new(1, -112, 0, 31), 10, COLORS.muted)
    local button = create("TextButton", {
        Name = "Toggle_" .. key, Position = UDim2.new(1, -88, 0.5, -15),
        Size = UDim2.fromOffset(72, 30), BackgroundColor3 = COLORS.red,
        BorderSizePixel = 0, Font = Enum.Font.GothamBold, Text = "OFF",
        TextSize = 12, TextColor3 = Color3.fromRGB(255, 255, 255), AutoButtonColor = true
    }, row)
    corner(button, 7)
    toggle_controls[key] = button
    return button
end

local function toggle_text(key)
    local button = toggle_controls[key]
    if not button then return end
    local enabled = state[key]
    button.Text = enabled and "ON" or "OFF"
    button.BackgroundColor3 = enabled and COLORS.green or COLORS.red
end

local function set_state(key, value)
    state[key] = value == true
    toggle_text(key)
    save_config()
end

-- Main page.
local main_page = make_page("Main")
page_label(main_page, "GAME AUTOMATION CONTROL", 24, 12, COLORS.accent)
local _, main_status = status_card(main_page, "Initializing scanner...", 128)
local _, main_features = status_card(main_page, "Auto Write: OFF\nAuto Write Fast: OFF\nAuto Play: OFF\nAuto Ready: OFF", 132)
local fps_toggle = add_toggle(main_page, "show_fps_ping", "Show FPS & Ping", "Show a draggable FPS / Ping panel at the top centre of the screen.")
page_label(main_page, "Auto Write submits one word at a time from the current category. The category reader runs internally for Auto Write and category JSON export; there is no separate Auto Detect control. Auto Play handles bot-seat interactions and never submits category words.", 75, 11)

-- Auto Write page.
local write_page = make_page("Auto Write")
page_label(write_page, "CATEGORY-MATCHED ANSWER ENTRY", 24, 12, COLORS.accent)
local auto_write_toggle = add_toggle(write_page, "auto_write", "Auto Write", "ON writes one unused word from the currently detected category.")
local write_toggle = add_toggle(write_page, "auto_write_fast", "Auto Write Fast", "ON shortens the delay between individual word submissions.")
local _, write_status = status_card(write_page, "Auto Write: OFF\nMode: normal\nCategory: -\nAnswer field: not found\nLast written: -", 132)
page_label(write_page, "Auto Write is the only feature that submits category words. It pauses when the category is unknown, no matching word bank exists, or the answer TextBox cannot be identified.", 65, 11)

-- Auto Play page.
local play_page = make_page("Auto Play")
page_label(play_page, "BOT TABLE AUTO QUEUE", 24, 12, COLORS.accent)
local play_toggle = add_toggle(play_page, "auto_play", "Auto Play", "Find an invited bot seat, walk to it, sit, and accept explicit bot-match actions.")
local _, play_status = status_card(play_page, "Bot status: idle\nTarget: -\nSeat: not detected\nAuto Write: independent", 122)
page_label(play_page, "Auto Play does not type or submit answers. It walks to an invited bot seat using cached prompts and a throttled path calculation, then activates visible Sit and clearly labelled bot / opponent controls.", 82, 11)

-- Auto Ready page.
local ready_page = make_page("Auto Ready")
page_label(ready_page, "LOBBY READY CONTROL", 24, 12, COLORS.accent)
local ready_toggle = add_toggle(ready_page, "auto_ready", "Auto Ready", "Lightweight cached scan for visible buttons or prompts explicitly labelled Ready; rearms on round/state changes.")
local _, ready_status_label = status_card(ready_page, "Status: disabled\nReady control: not detected", 112)
page_label(ready_page, "This feature does not press generic Play, Join, Shop, or other unrelated buttons.", 50, 11)

-- Word Bank page.
local bank_page = make_page("Word Bank")
page_label(bank_page, "AVAILABLE CATEGORY WORDS", 24, 12, COLORS.accent)
local _, bank_status = status_card(bank_page, "Loading word bank...", 620)

-- Settings page.
local settings_page = make_page("Settings")
page_label(settings_page, "PERSISTENCE & RECOVERY", 24, 12, COLORS.accent)
local rejoin_toggle = add_toggle(settings_page, "auto_rejoin", "Auto Rejoin If Disconnected", "Look for Roblox's visible reconnect / retry control after a disconnect.")
local reexecute_toggle = add_toggle(settings_page, "auto_reexecute", "Auto Re-Execute If Rejoined", "Queue this script across a teleport when the executor supports queue_on_teleport().")
local save_config_button = create("TextButton", {
    Name = "SaveConfigNow", Size = UDim2.new(1, -5, 0, 38),
    BackgroundColor3 = COLORS.accent2, BorderSizePixel = 0,
    Font = Enum.Font.GothamBold, Text = "Save Config Now (.json)",
    TextSize = 12, TextColor3 = Color3.fromRGB(245, 250, 250), AutoButtonColor = true
}, settings_page)
corner(save_config_button, 7)
local save_categories_button = create("TextButton", {
    Name = "SaveCategoriesJSON", Size = UDim2.new(1, -5, 0, 38),
    BackgroundColor3 = COLORS.accent2, BorderSizePixel = 0,
    Font = Enum.Font.GothamBold, Text = "Save Category Data (.json)",
    TextSize = 12, TextColor3 = Color3.fromRGB(245, 250, 250), AutoButtonColor = true
}, settings_page)
corner(save_categories_button, 7)
local _, category_export_label = status_card(settings_page, category_export_status, 66)
local _, settings_status = status_card(settings_page, "Config: " .. config_status .. "\nRejoin: " .. rejoin_status, 86)
page_label(settings_page, "Config file: " .. CONFIG_FILE .. "\nAuto re-execute requires this script file to be readable by the executor as " .. SCRIPT_FILE .. ". The executor must support queue_on_teleport / queueonteleport.", 74, 11)

local function select_navigation(index)
    selected_navigation_index = index
    local name = navigation[index]
    content_title.Text = name
    for row_index, row in ipairs(nav_rows) do
        local selected = row_index == index
        row.button.BackgroundTransparency = selected and 0.1 or 1
        row.selection_bar.Visible = selected
        row.label.TextColor3 = selected and COLORS.accent or Color3.fromRGB(207, 209, 209)
    end
    for page_name, page in pairs(pages) do
        page.Visible = page_name == name
    end
end

for index, row in ipairs(nav_rows) do
    row.button.MouseButton1Click:Connect(function()
        select_navigation(index)
    end)
end

-- Runtime detection helpers.
local function object_path(object)
    local parts = {}
    local current = object
    while current and current ~= Workspace and current ~= player:FindFirstChildOfClass("PlayerGui") and #parts < 9 do
        table.insert(parts, 1, current.Name)
        current = current.Parent
    end
    return table.concat(parts, ".")
end

local function is_visible(object)
    local current = object
    while current and current ~= Workspace do
        if current:IsA("GuiObject") and not current.Visible then
            return false
        end
        if (current:IsA("ScreenGui") or current:IsA("BillboardGui") or current:IsA("SurfaceGui")) and not current.Enabled then
            return false
        end
        current = current.Parent
    end
    return true
end

local function is_text_object(object)
    return object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox")
end

local function category_label_candidate(object)
    if not is_text_object(object) or not is_visible(object) then
        return nil
    end
    local path = string.lower(object_path(object))
    if not string.find(path, "categorybillboard", 1, true) then
        return nil
    end
    local candidate = normalize(object.Text)
    if #candidate < 3 or #candidate > 70 then
        return nil
    end
    local lower = candidate:lower()
    if lower == "value" or lower == "category" or lower == "waiting" then
        return nil
    end
    return candidate
end

-- Cache relevant UI/world objects on DescendantAdded instead of repeatedly walking the
-- entire Workspace tree. This significantly reduces recurring scan cost.
local cached_text_objects = setmetatable({}, { __mode = "k" })
local cached_category_objects = setmetatable({}, { __mode = "k" })
local cached_word_value_objects = setmetatable({}, { __mode = "k" })
local cached_text_boxes = setmetatable({}, { __mode = "k" })
local cached_buttons = setmetatable({}, { __mode = "k" })
local cached_proximity_prompts = setmetatable({}, { __mode = "k" })
local cached_round_text_objects = setmetatable({}, { __mode = "k" })
local cache_bound_roots = setmetatable({}, { __mode = "k" })
local cache_connections = {}

local function cache_object(object)
    if is_text_object(object) then
        cached_text_objects[object] = true
        if object:IsA("TextBox") then
            cached_text_boxes[object] = true
        end

        local path = string.lower(object_path(object))
        if string.find(path, "categorybillboard", 1, true) then
            cached_category_objects[object] = true
        end
        if string.find(path, "round", 1, true)
            or string.find(path, "phase", 1, true)
            or string.find(path, "matchstatus", 1, true) then
            cached_round_text_objects[object] = true
        end
    elseif object:IsA("StringValue") then
        local path = string.lower(object_path(object))
        if string.find(path, "categorybillboard", 1, true) then
            cached_category_objects[object] = true
        end
        if string.find(path, "answer", 1, true)
            or string.find(path, "submitted", 1, true)
            or string.find(path, "lastword", 1, true)
            or string.find(path, "word", 1, true) then
            cached_word_value_objects[object] = true
        end
    end

    if object:IsA("TextButton") or object:IsA("ImageButton") then
        cached_buttons[object] = true
    elseif object:IsA("ProximityPrompt") then
        cached_proximity_prompts[object] = true
    end
end

local function uncache_object(object)
    cached_text_objects[object] = nil
    cached_category_objects[object] = nil
    cached_word_value_objects[object] = nil
    cached_text_boxes[object] = nil
    cached_buttons[object] = nil
    cached_proximity_prompts[object] = nil
    cached_round_text_objects[object] = nil
end

local function bind_cache_root(root)
    if not root or cache_bound_roots[root] then
        return
    end
    cache_bound_roots[root] = true
    local ok, descendants = pcall(function()
        return root:GetDescendants()
    end)
    if ok then
        for _, object in ipairs(descendants) do
            cache_object(object)
        end
    end
    table.insert(cache_connections, root.DescendantAdded:Connect(cache_object))
    table.insert(cache_connections, root.DescendantRemoving:Connect(uncache_object))
end

bind_cache_root(Workspace)
local initial_player_gui = player:FindFirstChildOfClass("PlayerGui")
if initial_player_gui then
    bind_cache_root(initial_player_gui)
end
table.insert(cache_connections, player.ChildAdded:Connect(function(child)
    if child:IsA("PlayerGui") then
        bind_cache_root(child)
    end
end))

local function update_detected_word(object)
    if not object or not object.Parent or not is_text_object(object) or not is_visible(object) then
        return
    end

    local path = string.lower(object_path(object))
    if string.find(path, "chat", 1, true)
        or string.find(path, "search", 1, true)
        or string.find(path, "password", 1, true)
        or string.find(path, "categorybillboard", 1, true) then
        return
    end

    local is_word_path = string.find(path, "answer", 1, true)
        or string.find(path, "submitted", 1, true)
        or string.find(path, "lastword", 1, true)
        or string.find(path, "word", 1, true)

    if object:IsA("TextBox") then
        local value = normalize(object.Text)
        local placeholder = normalize(object.PlaceholderText):lower()
        local answer_placeholder = string.find(placeholder, "word", 1, true)
            or string.find(placeholder, "answer", 1, true)
            or string.find(placeholder, "type", 1, true)
            or string.find(placeholder, "enter", 1, true)
        if value ~= "" and (is_word_path or answer_placeholder) and #value <= 50 then
            latest_detected_word = value
        end
    elseif is_word_path then
        local value = normalize(object.Text)
        local extracted = value:match("^[Ww]ord%s*:%s*(.+)$")
            or value:match("^[Aa]nswer%s*:%s*(.+)$")
            or value
        if #extracted >= 2 and #extracted <= 50 then
            latest_detected_word = extracted
        end
    end
end

local function viewport_distance(object)
    if not object or not object:IsA("GuiObject") then return math.huge end
    local camera_now = Workspace.CurrentCamera
    if not camera_now then return math.huge end
    local size = object.AbsoluteSize
    if size.X <= 0 or size.Y <= 0 then return math.huge end
    local position = object.AbsolutePosition
    local center_x = position.X + size.X / 2
    local center_y = position.Y + size.Y / 2
    local viewport = camera_now.ViewportSize
    local dx = center_x - viewport.X / 2
    local dy = center_y - viewport.Y / 2
    return dx * dx + dy * dy
end

local function character_root()
    local character = player.Character
    return character and (character:FindFirstChild("HumanoidRootPart") or character.PrimaryPart)
end

local function player_category_anchor()
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if humanoid and humanoid.SeatPart then
        return humanoid.SeatPart.Position
    end
    local root = character_root()
    return root and root.Position or nil
end

local function world_position_of(instance)
    local current = instance
    while current and current ~= Workspace do
        if current:IsA("BillboardGui") or current:IsA("SurfaceGui") then
            local ok, adornee = pcall(function() return current.Adornee end)
            if ok and adornee then
                if adornee:IsA("BasePart") then return adornee.Position end
                if adornee:IsA("Model") then
                    local pivot_ok, pivot = pcall(function() return adornee:GetPivot() end)
                    if pivot_ok then return pivot.Position end
                end
            end
        elseif current:IsA("BasePart") then
            return current.Position
        elseif current:IsA("Model") then
            local ok, pivot = pcall(function() return current:GetPivot() end)
            if ok then return pivot.Position end
        end
        current = current.Parent
    end
    return nil
end

local function category_distance(object)
    local anchor = player_category_anchor()
    local world_position = world_position_of(object)
    if anchor and world_position then
        return (anchor - world_position).Magnitude
    end
    if object:IsA("GuiObject") then
        return viewport_distance(object)
    end
    return math.huge
end

local function scan_game_ui()
    local player_gui = player:FindFirstChildOfClass("PlayerGui")
    for object in pairs(cached_text_objects) do
        if object.Parent then
            local in_player_gui = player_gui and object:IsDescendantOf(player_gui)
            if in_player_gui then
                update_detected_word(object)
            elseif object:IsDescendantOf(Workspace) then
                local path = string.lower(object_path(object))
                if string.find(path, "answer", 1, true) or string.find(path, "word", 1, true)
                    or string.find(path, "submitted", 1, true) then
                    update_detected_word(object)
                end
            end
        else
            cached_text_objects[object] = nil
        end
    end
    for object in pairs(cached_word_value_objects) do
        if object.Parent then
            local value = normalize(object.Value)
            if #value >= 2 and #value <= 50 then
                latest_detected_word = value
            end
        else
            cached_word_value_objects[object] = nil
        end
    end

    local candidates_by_key = {}
    for object in pairs(cached_category_objects) do
        if not object.Parent then
            cached_category_objects[object] = nil
        else
            local category
            local source
            if object:IsA("StringValue") then
                local path = string.lower(object_path(object))
                if string.find(path, "categorybillboard", 1, true) then
                    category = normalize(object.Value)
                    source = "CategoryBillboard.StringValue"
                end
            else
                category = category_label_candidate(object)
                source = "CategoryBillboard.Text"
            end

            if category and #category >= 3 and #category <= 70 then
                local previous = category_object_text[object]
                if previous ~= category then
                    if previous ~= nil then
                        category_object_text._last_changed = category
                        category_object_text._last_changed_at = os.clock()
                    end
                    category_object_text[object] = category
                end

                record_detected_category(category, source)
                local key = category_key(category)
                local distance = category_distance(object)
                local existing = candidates_by_key[key]
                if not existing or distance < existing.distance then
                    candidates_by_key[key] = {
                        name = category,
                        distance = distance,
                        known_word_bank = WORD_BANK_INDEX[CATEGORY_ALIASES[key] or key] ~= nil
                    }
                end
            end
        end
    end

    local candidates = {}
    for _, candidate in pairs(candidates_by_key) do
        table.insert(candidates, candidate)
    end
    if #candidates == 0 then
        return
    end

    table.sort(candidates, function(a, b)
        if a.distance == b.distance and a.known_word_bank ~= b.known_word_bank then
            return a.known_word_bank
        end
        return a.distance < b.distance
    end)

    -- Select the nearest board to the player's current seat. Prefer a known Word Bank
    -- category only when two candidate boards are effectively at the same distance.
    local picked = candidates[1].name
    local recent_change = category_object_text._last_changed
    local recent_at = category_object_text._last_changed_at or 0
    if recent_change and os.clock() - recent_at <= 1.5 then
        for _, candidate in ipairs(candidates) do
            if category_key(candidate.name) == category_key(recent_change)
                and candidate.distance <= candidates[1].distance + 12 then
                picked = recent_change
                break
            end
        end
    end

    if category_key(picked) == category_key(current_category or "") then
        pending_category = nil
        pending_count = 0
    elseif category_key(picked) == category_key(pending_category or "") then
        pending_count = pending_count + 1
    else
        pending_category = picked
        pending_count = 1
    end

    if pending_count >= 2 then
        local category_changed = current_category ~= nil
            and category_key(current_category) ~= category_key(picked)
        current_category = picked
        pending_category = nil
        pending_count = 0
        if category_changed then
            ready_round_generation = ready_round_generation + 1
            ready_clicked = setmetatable({}, { __mode = "k" })
        end
        last_action = WORD_BANK_INDEX[category_key(picked)]
            and ("Detected category + Word Bank: " .. picked)
            or ("Detected category (no Word Bank match): " .. picked)
    end
end

local function path_has_forbidden_word(path)
    path = string.lower(path)
    return string.find(path, "chat", 1, true)
        or string.find(path, "search", 1, true)
        or string.find(path, "password", 1, true)
        or string.find(path, "feedback", 1, true)
end

local function find_answer_textbox()
    local player_gui = player:FindFirstChildOfClass("PlayerGui")
    if not player_gui then return nil end

    local best, best_score = nil, -1
    local eligible_count = 0
    local only_candidate = nil

    for object in pairs(cached_text_boxes) do
        if object.Parent and object:IsDescendantOf(player_gui)
            and is_visible(object) and object.Active then
            local path = object_path(object)
            if not path_has_forbidden_word(path) then
                eligible_count = eligible_count + 1
                only_candidate = object
                local lower = string.lower(path .. "." .. object.Name)
                local placeholder = string.lower(normalize(object.PlaceholderText))
                local score = 0
                if string.find(lower, "answer", 1, true) then score = score + 10 end
                if string.find(lower, "word", 1, true) then score = score + 8 end
                if string.find(lower, "input", 1, true) then score = score + 6 end
                if string.find(lower, "entry", 1, true) then score = score + 5 end
                if string.find(lower, "write", 1, true) then score = score + 4 end
                if string.find(placeholder, "answer", 1, true) then score = score + 8 end
                if string.find(placeholder, "word", 1, true) then score = score + 8 end
                if string.find(placeholder, "type", 1, true)
                    or string.find(placeholder, "enter", 1, true) then score = score + 3 end
                if score > best_score then
                    best, best_score = object, score
                end
            end
        end
    end

    if best and best_score > 0 then
        return best
    end
    if eligible_count == 1 then
        return only_candidate
    end
    return nil
end

local function get_word_list(category)
    if not category then return nil end
    local normalized = category_key(category)
    normalized = CATEGORY_ALIASES[normalized] or normalized
    return WORD_BANK_INDEX[normalized]
end

local function next_word(category)
    local list = get_word_list(category)
    if not list then return nil, nil, 0 end
    local key = category_key(category)
    key = CATEGORY_ALIASES[key] or key
    local index = word_index[key] or 1
    used_words[key] = used_words[key] or {}
    while index <= #list do
        local candidate = list[index]
        local word_key = key_of(candidate)
        if not used_words[key][word_key] then
            return candidate, index, #list
        end
        index = index + 1
    end

    -- Recycle the list after every unique entry has been used, so later rounds can continue.
    used_words[key] = {}
    word_index[key] = 1
    return list[1], 1, #list
end

local function mark_word_used(category, word, index)
    local key = category_key(category)
    key = CATEGORY_ALIASES[key] or key
    used_words[key] = used_words[key] or {}
    used_words[key][key_of(word)] = true
    word_index[key] = (index or 0) + 1
end

local function submit_word(textbox, word)
    if not textbox or not textbox:IsA("TextBox") or not is_visible(textbox) then
        last_action = "Write skipped: answer field is no longer available."
        return false
    end
    word = normalize(word)
    if word == "" or string.find(word, "[%c]") then
        last_action = "Write skipped: invalid word entry."
        return false
    end
    local ok, err = pcall(function()
        textbox:CaptureFocus()
        textbox.Text = word
        task.wait(0.08)
        if textbox.Parent then
            textbox:ReleaseFocus(true)
        end
    end)
    if not ok then
        last_action = "Write failed: " .. tostring(err)
        return false
    end
    return true
end

local function update_ready_round_marker()
    local candidates = {}
    local player_gui = player:FindFirstChildOfClass("PlayerGui")
    if not player_gui then return end

    for object in pairs(cached_round_text_objects) do
        if object.Parent and object:IsDescendantOf(player_gui)
            and is_text_object(object) and is_visible(object) then
            local path = string.lower(object_path(object))
            local text = key_of(object.Text)
            if text ~= "" and #text <= 48 then
                local marker
                local round_number = text:match("^round%s*(%d+)")
                if round_number then
                    marker = "round " .. round_number
                elseif text == "intermission" or text == "game over" or text == "round over"
                    or text == "next round" or text == "results" or text == "match ended"
                    or text == "waiting for players" then
                    marker = text
                end
                if marker then
                    table.insert(candidates, path .. "=" .. marker)
                end
            end
        end
    end

    table.sort(candidates)
    local marker = candidates[1] or ""
    if marker ~= "" and marker ~= ready_round_marker then
        if ready_round_marker ~= "" then
            ready_round_generation = ready_round_generation + 1
            ready_clicked = setmetatable({}, { __mode = "k" })
        end
        ready_round_marker = marker
    end
end

local function should_activate_ready(object, signature)
    local previous = ready_clicked[object]
    if not previous then return true end
    if previous.signature ~= signature then return true end
    if previous.round_generation ~= ready_round_generation then return true end
    return false
end

local function mark_ready_activated(object, signature)
    ready_clicked[object] = {
        signature = signature,
        activated_at = os.clock(),
        round_generation = ready_round_generation
    }
end

local function scan_ready_controls()
    update_ready_round_marker()
    local player_gui = player:FindFirstChildOfClass("PlayerGui")
    if player_gui then
        for object in pairs(cached_buttons) do
            if object.Parent and object:IsDescendantOf(player_gui)
                and (object:IsA("TextButton") or object:IsA("ImageButton")) then
                if not is_visible(object) or not object.Active then
                    ready_clicked[object] = nil
                else
                    local button_text = object:IsA("TextButton") and key_of(object.Text) or ""
                    local path = string.lower(object_path(object) .. "." .. object.Name)
                    local ready_text = button_text == "ready" or button_text == "ready up"
                        or button_text:match("^ready[%s%p]") ~= nil
                    local not_ready_state = button_text == "unready"
                        or button_text == "already ready"
                        or string.find(button_text, "not ready", 1, true) ~= nil
                        or string.find(button_text, "waiting", 1, true) ~= nil
                    local ready_path = string.find(path, "readybutton", 1, true)
                        or string.find(path, "ready_button", 1, true)
                    local explicitly_ready = not not_ready_state and (ready_text or ready_path)
                    local signature = path .. "|" .. button_text
                    if explicitly_ready and should_activate_ready(object, signature) then
                        local ok = pcall(function() object:Activate() end)
                        if ok then
                            mark_ready_activated(object, signature)
                            ready_status = "Ready activated for round marker: " .. (ready_round_marker ~= "" and ready_round_marker or "cycle")
                            last_action = "Auto Ready activated a visible Ready control."
                        end
                    elseif not explicitly_ready then
                        ready_clicked[object] = nil
                    end
                end
            end
        end
    end

    for object in pairs(cached_proximity_prompts) do
        if object.Parent and object:IsDescendantOf(Workspace) and object:IsA("ProximityPrompt") then
            if not object.Enabled then
                ready_clicked[object] = nil
            else
                local action = key_of(object.ActionText)
                local prompt_name = string.lower(object.Name)
                local not_ready_state = action == "unready" or action == "already ready"
                    or action == "not ready"
                local explicitly_ready = not not_ready_state and (
                    action == "ready" or action == "ready up"
                    or string.find(prompt_name, "ready", 1, true) ~= nil
                )
                local signature = object:GetFullName() .. "|" .. action
                if explicitly_ready and should_activate_ready(object, signature) then
                    local ok = pcall(function()
                        local fire_prompt
                        pcall(function() fire_prompt = fireproximityprompt end)
                        if type(fire_prompt) == "function" then
                            fire_prompt(object)
                        else
                            object:InputHoldBegin()
                            local hold = math.max(0, object.HoldDuration)
                            task.delay(hold, function()
                                if object.Parent and object.Enabled then
                                    pcall(function() object:InputHoldEnd() end)
                                end
                            end)
                        end
                    end)
                    if ok then
                        mark_ready_activated(object, signature)
                        ready_status = "Ready prompt activated for next round"
                        last_action = "Auto Ready activated a Ready prompt."
                    end
                elseif not explicitly_ready then
                    ready_clicked[object] = nil
                end
            end
        end
    end
end

local BOT_HINTS = { "bot", "npc", "opponent", "computer", "ai" }
local BOT_ACTIONS = {
    accept = true,
    fight = true,
    challenge = true,
    battle = true,
    play = true,
    start = true,
    join = true,
    duel = true,
    ["start battle"] = true,
    ["play bot"] = true,
    ["fight bot"] = true,
    ["start match"] = true,
    ["join match"] = true,
    ["accept opponent"] = true,
    ["challenge bot"] = true
}

local function contains_bot_hint(value)
    value = string.lower(tostring(value or ""))
    for _, hint in ipairs(BOT_HINTS) do
        if hint == "ai" then
            if string.find(value, "%f[%w]ai%f[%W]") then return true end
        elseif string.find(value, hint, 1, true) then
            return true
        end
    end
    return false
end

local function has_bot_invitation()
    local player_gui = player:FindFirstChildOfClass("PlayerGui")
    if not player_gui then return false end
    for object in pairs(cached_text_objects) do
        if object.Parent and object:IsDescendantOf(player_gui)
            and is_text_object(object) and is_visible(object) then
            local path = string.lower(object_path(object))
            local text = normalize(object.Text)
            if string.find(path, "opponentpromptui", 1, true)
                and string.find(string.lower(text), "needs an opponent", 1, true) then
                local bot_name = normalize((text:gsub("%s+[Nn]eeds an opponent.*$", "")))
                return true, text, bot_name
            end
        end
    end
    return false
end

local function find_invited_bot_position(invite_name)
    if not invite_name or invite_name == "" then return nil end
    local target = key_of(invite_name)
    for _, object in ipairs(Workspace:GetDescendants()) do
        if object:IsA("Model") and key_of(object.Name) == target then
            local ok, pivot = pcall(function() return object:GetPivot() end)
            if ok then return pivot.Position end
        elseif is_text_object(object) and is_visible(object) then
            local label = key_of(object.Text)
            if label == target then
                local position = world_position_of(object)
                if position then return position end
            end
        end
    end
    return nil
end

local function prompt_position(prompt)
    local parent = prompt and prompt.Parent
    if parent and parent:IsA("Attachment") then
        return parent.WorldPosition
    end
    return prompt and world_position_of(prompt) or nil
end

local function prompt_distance(prompt)
    local root = character_root()
    local position = prompt_position(prompt)
    if not root or not position then return math.huge end
    return (root.Position - position).Magnitude
end

local bot_position_cache_name = ""
local bot_position_cache = nil
local bot_position_cache_at = 0

local function find_bot_sit_prompt()
    local invite_visible, invite_text, invite_name = has_bot_invitation()
    if invite_visible and invite_name and invite_name ~= "" then
        if key_of(invite_name) ~= key_of(bot_position_cache_name)
            or os.clock() - bot_position_cache_at >= 5 then
            bot_position_cache_name = invite_name
            bot_position_cache = find_invited_bot_position(invite_name)
            bot_position_cache_at = os.clock()
        end
    else
        bot_position_cache_name = ""
        bot_position_cache = nil
    end
    local bot_position = invite_visible and bot_position_cache or nil
    local candidates = {}
    for object in pairs(cached_proximity_prompts) do
        if object.Parent and object:IsDescendantOf(Workspace)
            and object:IsA("ProximityPrompt") and object.Enabled then
            local action = key_of(object.ActionText)
            if action == "sit" or action == "sit down" then
                local context = object_path(object) .. " " .. object.Name .. " " .. tostring(object.ObjectText)
                local bot_hint = contains_bot_hint(context)
                local distance = prompt_distance(object)
                local position = prompt_position(object)
                local bot_distance = bot_position and position and (bot_position - position).Magnitude or math.huge
                -- If a bot name is present, prefer the seat closest to that NPC.
                -- Otherwise allow a generic Sit prompt only while a bot invitation is visible.
                if (bot_hint or invite_visible) and distance <= 80 then
                    table.insert(candidates, {
                        prompt = object,
                        distance = distance,
                        bot_distance = bot_distance,
                        bot_hint = bot_hint,
                        invite = invite_text
                    })
                end
            end
        end
    end
    table.sort(candidates, function(a, b)
        if a.bot_hint ~= b.bot_hint then return a.bot_hint end
        if a.bot_distance ~= b.bot_distance then return a.bot_distance < b.bot_distance end
        return a.distance < b.distance
    end)
    return candidates[1]
end

local function find_bot_action_control()
    local player_gui = player:FindFirstChildOfClass("PlayerGui")
    if not player_gui then return nil end
    for activated in pairs(activated_bot_controls) do
        if not activated.Parent or not is_visible(activated)
            or ((activated:IsA("TextButton") or activated:IsA("ImageButton")) and not activated.Active) then
            activated_bot_controls[activated] = nil
        end
    end
    for object in pairs(cached_buttons) do
        if object.Parent and object:IsDescendantOf(player_gui)
            and (object:IsA("TextButton") or object:IsA("ImageButton"))
            and object.Active and is_visible(object) then
            local path = string.lower(object_path(object))
            local text = object:IsA("TextButton") and key_of(object.Text) or ""
            local label = key_of(object.Name .. " " .. text)
            local in_bot_context = string.find(path, "opponent", 1, true)
                or string.find(path, "bot", 1, true)
                or string.find(path, "duel", 1, true)
                or string.find(path, "match", 1, true)
            local rejected = string.find(label, "dismiss", 1, true)
                or string.find(label, "decline", 1, true)
                or string.find(label, "cancel", 1, true)
                or string.find(label, "exit", 1, true)
            local accepted = BOT_ACTIONS[text] == true
                or BOT_ACTIONS[key_of(object.Name)] == true
                or string.find(label, "accept opponent", 1, true) ~= nil
                or string.find(label, "fight bot", 1, true) ~= nil
                or string.find(label, "challenge bot", 1, true) ~= nil
            if in_bot_context and accepted and not rejected and not activated_bot_controls[object] then
                return object
            end
        end
    end
    return nil
end

local function find_bot_action_prompt()
    local best, best_distance = nil, math.huge
    for activated in pairs(activated_bot_controls) do
        if not activated.Parent or not is_visible(activated)
            or (activated:IsA("ProximityPrompt") and not activated.Enabled)
            or ((activated:IsA("TextButton") or activated:IsA("ImageButton")) and not activated.Active) then
            activated_bot_controls[activated] = nil
        end
    end
    for object in pairs(cached_proximity_prompts) do
        if object.Parent and object:IsDescendantOf(Workspace)
            and object:IsA("ProximityPrompt") and object.Enabled and not activated_bot_controls[object] then
            local action = key_of(object.ActionText)
            local context = object_path(object) .. " " .. object.Name .. " " .. tostring(object.ObjectText)
            local bot_context = contains_bot_hint(context)
            local is_bot_action = BOT_ACTIONS[action] == true
            if is_bot_action and bot_context then
                local distance = prompt_distance(object)
                if distance < best_distance then
                    best, best_distance = object, distance
                end
            end
        end
    end
    return best, best_distance
end

local walking_prompt = nil
local walking_character = nil
local walking_waypoints = nil
local walking_waypoint_index = 1
local walking_repath_at = 0
local walking_last_move_waypoint = nil

local function reset_walk_state()
    walking_prompt = nil
    walking_character = nil
    walking_waypoints = nil
    walking_waypoint_index = 1
    walking_repath_at = 0
    walking_last_move_waypoint = nil
end

local function walk_to_prompt(prompt)
    local root = character_root()
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local target = prompt_position(prompt)
    if not root or not humanoid or not target then
        bot_status = "Cannot locate character or bot seat."
        reset_walk_state()
        return false
    end

    local max_distance = math.max(4, math.min(prompt.MaxActivationDistance - 1, 8))
    if (root.Position - target).Magnitude <= max_distance then
        reset_walk_state()
        return true
    end

    local now = os.clock()
    local needs_path = walking_prompt ~= prompt
        or walking_character ~= character
        or walking_waypoints == nil
        or now >= walking_repath_at

    if needs_path then
        walking_prompt = prompt
        walking_character = character
        walking_waypoints = nil
        walking_waypoint_index = 1
        walking_last_move_waypoint = nil
        walking_repath_at = now + 3.5

        local path
        local path_ok = pcall(function()
            path = PathfindingService:CreatePath({
                AgentRadius = 2,
                AgentHeight = 5,
                AgentCanJump = true,
                WaypointSpacing = 5
            })
            path:ComputeAsync(root.Position, target)
        end)

        if path_ok and path and path.Status == Enum.PathStatus.Success then
            walking_waypoints = path:GetWaypoints()
        else
            walking_waypoints = {
                { Position = target, Action = Enum.PathWaypointAction.Walk }
            }
        end
    end

    while walking_waypoints and walking_waypoint_index <= #walking_waypoints do
        local waypoint = walking_waypoints[walking_waypoint_index]
        local current_root = character_root()
        if not current_root then
            reset_walk_state()
            return false
        end
        if (current_root.Position - waypoint.Position).Magnitude <= 3 then
            walking_waypoint_index = walking_waypoint_index + 1
            walking_last_move_waypoint = nil
        else
            break
        end
    end

    local waypoint = walking_waypoints and walking_waypoints[walking_waypoint_index]
    if waypoint then
        if waypoint.Action == Enum.PathWaypointAction.Jump then
            humanoid.Jump = true
        end
        if walking_last_move_waypoint ~= walking_waypoint_index then
            humanoid:MoveTo(waypoint.Position)
            walking_last_move_waypoint = walking_waypoint_index
        end
        bot_status = "Walking to bot seat..."
        return false
    end

    -- Keep an empty path cached until the repath deadline; do not recompute every poll.
    walking_waypoints = {}
    return false
end

local function activate_proximity_prompt(prompt)
    if not prompt or not prompt.Parent or not prompt.Enabled then return false end
    if prompt_distance(prompt) > prompt.MaxActivationDistance + 1 then
        bot_status = "Bot prompt is still out of reach."
        return false
    end

    local ok = pcall(function()
        local fire_prompt
        pcall(function() fire_prompt = fireproximityprompt end)
        if type(fire_prompt) == "function" then
            fire_prompt(prompt)
        else
            prompt:InputHoldBegin()
            if prompt.HoldDuration > 0 then
                task.wait(prompt.HoldDuration)
            end
            prompt:InputHoldEnd()
        end
    end)

    if ok then
        activated_bot_controls[prompt] = true
    end
    return ok
end

local function activate_bot_control(control)
    if not control or not control.Parent then return false end
    local ok = pcall(function() control:Activate() end)
    if ok then
        activated_bot_controls[control] = true
        bot_status = "Activated bot control: " .. (control:IsA("TextButton") and normalize(control.Text) or control.Name)
    end
    return ok
end

local function run_auto_play_step()
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not humanoid then
        bot_status = "Waiting for character..."
        return
    end

    local category_signature = key_of(current_category or "")
    local invite_visible, invite_text = has_bot_invitation()
    local invite_signature = invite_visible and key_of(invite_text or "") or ""
    local new_invitation = invite_signature ~= "" and invite_signature ~= bot_invite_signature

    if bot_round_generation ~= ready_round_generation
        or (category_signature ~= "" and category_signature ~= bot_round_category)
        or new_invitation then
        activated_bot_controls = setmetatable({}, { __mode = "k" })
        bot_round_generation = ready_round_generation
        bot_round_category = category_signature
    end
    bot_invite_signature = invite_signature

    local action_control = find_bot_action_control()
    if action_control then
        activate_bot_control(action_control)
        return
    end

    local action_prompt, action_distance = find_bot_action_prompt()
    if action_prompt then
        if action_distance > action_prompt.MaxActivationDistance then
            local reached = walk_to_prompt(action_prompt)
            if reached then
                activate_proximity_prompt(action_prompt)
            end
        else
            reset_walk_state()
            activate_proximity_prompt(action_prompt)
        end
        return
    end

    if humanoid.SeatPart then
        reset_walk_state()
        bot_target_name = humanoid.SeatPart:GetFullName()
        if current_category and find_answer_textbox() then
            bot_status = "Bot match active: " .. current_category .. ". Auto Write remains separate."
        else
            bot_status = "Seated at table; waiting for bot match/category."
        end
        return
    end

    local candidate = find_bot_sit_prompt()
    if not candidate then
        local invite_visible = has_bot_invitation()
        bot_status = invite_visible and "Bot invitation visible; no usable Sit prompt found." or "Searching for a bot-labelled seat / invitation..."
        return
    end

    bot_target_name = candidate.invite or candidate.prompt.ObjectText or candidate.prompt:GetFullName()
    if candidate.distance > candidate.prompt.MaxActivationDistance then
        local reached = walk_to_prompt(candidate.prompt)
        if not reached then
            return
        end
    else
        reset_walk_state()
    end

    if activate_proximity_prompt(candidate.prompt) then
        bot_status = "Sit interaction sent; checking bot match."
        local seated_humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if seated_humanoid and seated_humanoid.SeatPart then
            bot_status = "Seated at bot table; waiting for match."
        end
    else
        bot_status = "Could not activate Sit prompt; retrying."
    end
end

local function count_categories()
    local count = 0
    for _ in pairs(detected_categories) do count = count + 1 end
    return count
end

local function build_word_bank_text()
    local names = {}
    for name in pairs(WORD_BANK) do table.insert(names, name) end
    table.sort(names)
    local lines = {}
    for _, name in ipairs(names) do
        table.insert(lines, string.format("• %s  (%d words)", name, #WORD_BANK[name]))
    end
    return "STARTER WORD BANK  |  " .. tostring(#names) .. " categories\n\n"
        .. table.concat(lines, "\n")
        .. "\n\nAdd or edit entries in WORD_BANK near the top of the script."
end

local word_bank_display_text = build_word_bank_text()

local function refresh_ui()
    local category = current_category or "Not detected"
    local feature_text = string.format(
        "Auto Write: %s\nAuto Write Fast: %s\nAuto Play: %s\nAuto Ready: %s\nAuto Rejoin: %s\nAuto Re-Execute: %s",
        state.auto_write and "ON" or "OFF",
        state.auto_write_fast and "ON" or "OFF",
        state.auto_play and "ON" or "OFF",
        state.auto_ready and "ON" or "OFF",
        state.auto_rejoin and "ON" or "OFF",
        state.auto_reexecute and "ON" or "OFF"
    )
    main_status.Text = string.format(
        "Current category: %s\nLatest detected word: %s\nCategories seen this session: %d\nAnswer field: %s\nLast action: %s",
        category, latest_detected_word, count_categories(), answer_box_status, last_action
    )
    main_features.Text = feature_text
    write_status.Text = string.format(
        "Auto Write: %s\nMode: %s\nCategory: %s\nDetected word: %s\nAnswer field: %s\nLast written: %s",
        state.auto_write and "ON" or "OFF",
        state.auto_write_fast and "FAST" or "NORMAL",
        category,
        latest_detected_word,
        answer_box_status,
        latest_written_word
    )
    play_status.Text = string.format(
        "Bot status: %s\nTarget: %s\nCurrent category: %s\nAuto Write: %s (independent)",
        bot_status,
        bot_target_name,
        category,
        state.auto_write and "ON" or "OFF"
    )
    ready_status_label.Text = string.format(
        "Status: %s\nControl scan: %s\nLast action: %s",
        state.auto_ready and "enabled" or "disabled",
        state.auto_ready and "looking for explicit Ready control" or "paused",
        ready_status
    )
    floating_performance.Visible = state.show_fps_ping
    performance_status.Text = string.format("FPS: %s   |   Ping: %s", tostring(fps_value), tostring(ping_value))
    category_export_label.Text = category_export_status
    settings_status.Text = string.format("Config: %s\nRejoin: %s", config_status, rejoin_status)
    bank_status.Text = word_bank_display_text
end

-- Wire the toggles.
auto_write_toggle.MouseButton1Click:Connect(function()
    set_state("auto_write", not state.auto_write)
    if state.auto_write then
        last_action = "Auto Write enabled; waiting for a confirmed category and matching word bank."
    else
        last_action = "Auto Write stopped."
    end
    refresh_ui()
end)
write_toggle.MouseButton1Click:Connect(function()
    set_state("auto_write_fast", not state.auto_write_fast)
    last_action = state.auto_write_fast and "Fast write cadence enabled." or "Normal write cadence enabled."
    refresh_ui()
end)
fps_toggle.MouseButton1Click:Connect(function()
    set_state("show_fps_ping", not state.show_fps_ping)
    refresh_ui()
end)
play_toggle.MouseButton1Click:Connect(function()
    set_state("auto_play", not state.auto_play)
    bot_status = state.auto_play and "Searching for a bot seat." or "Stopped"
    if state.auto_play then
        activated_bot_controls = setmetatable({}, { __mode = "k" })
    else
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if humanoid then humanoid:Move(Vector3.zero, false) end
    end
    refresh_ui()
end)
ready_toggle.MouseButton1Click:Connect(function()
    set_state("auto_ready", not state.auto_ready)
    ready_status = state.auto_ready and "Searching for Ready controls" or "Disabled"
    refresh_ui()
end)
rejoin_toggle.MouseButton1Click:Connect(function()
    set_state("auto_rejoin", not state.auto_rejoin)
    rejoin_status = state.auto_rejoin and "Monitoring Roblox disconnect prompt" or "Disabled"
    refresh_ui()
end)
reexecute_toggle.MouseButton1Click:Connect(function()
    set_state("auto_reexecute", not state.auto_reexecute)
    rejoin_status = state.auto_reexecute and "Will queue script on supported teleport" or "Re-execute queue disabled"
    refresh_ui()
end)
save_config_button.MouseButton1Click:Connect(function()
    save_config()
    refresh_ui()
end)
save_categories_button.MouseButton1Click:Connect(function()
    save_detected_categories()
    refresh_ui()
end)

-- Internal category reader. The Auto Detect UI feature is removed.
-- This background reader remains necessary for category-matched Auto Write
-- and for exporting the observed category list to JSON.
task.spawn(function()
    while alive do
        local ok, err = pcall(scan_game_ui)
        if not ok then
            last_action = "Category reader error: " .. tostring(err)
        end
        local textbox = find_answer_textbox()
        answer_box_status = textbox and object_path(textbox) or "Not found"
        if category_data_dirty and os.clock() - last_category_export >= 8 then
            save_detected_categories()
        end
        refresh_ui()
        task.wait(0.28)
    end
end)

-- Auto Write worker. This is the only worker allowed to submit category words.
task.spawn(function()
    while alive do
        if state.auto_write then
            local category = current_category
            local words = category and get_word_list(category)
            if not category then
                last_action = "Auto Write paused: waiting for a confirmed category."
                task.wait(0.45)
            elseif not words then
                last_action = "Auto Write paused: no exact word bank for " .. category
                task.wait(0.9)
            else
                local textbox = find_answer_textbox()
                if not textbox then
                    answer_box_status = "Not found"
                    last_action = "Auto Write paused: answer TextBox not identified."
                    task.wait(0.7)
                else
                    answer_box_status = object_path(textbox)
                    local word, word_position, total = next_word(category)
                    if not word then
                        last_action = "Word bank exhausted for " .. category .. " (" .. tostring(total) .. " words)."
                        task.wait(0.9)
                    else
                        local success = submit_word(textbox, word)
                        if success then
                            mark_word_used(category, word, word_position)
                            latest_written_word = word
                            latest_detected_word = word
                            last_action = "Auto Write: " .. category .. " -> " .. word
                            save_config()
                        end
                        task.wait(state.auto_write_fast and 0.42 or 1.15)
                    end
                end
            end
        else
            task.wait(0.2)
        end
    end
end)

-- Auto Play worker. It only approaches bot seats / explicit bot-match controls.
-- It never accesses the answer TextBox and never submits category words.
task.spawn(function()
    while alive do
        if state.auto_play then
            local ok, err = pcall(run_auto_play_step)
            if not ok then
                bot_status = "Auto Play error: " .. tostring(err)
            end
            refresh_ui()
            task.wait(0.35)
        else
            task.wait(0.30)
        end
    end
end)

local function get_executor_queue_function()
    local queue_fn = nil
    pcall(function()
        if type(getgenv) == "function" then
            local env = getgenv()
            queue_fn = env.queue_on_teleport or env.queueonteleport
        end
    end)
    if type(queue_fn) ~= "function" then
        pcall(function() queue_fn = queue_on_teleport end)
    end
    if type(queue_fn) ~= "function" then
        pcall(function() queue_fn = queueonteleport end)
    end
    if type(queue_fn) ~= "function" then
        pcall(function()
            if type(syn) == "table" then queue_fn = syn.queue_on_teleport end
        end)
    end
    return queue_fn
end

local function queue_script_reexecution()
    if reexecute_queued then
        return true
    end
    local queue_fn = get_executor_queue_function()
    if type(queue_fn) ~= "function" then
        rejoin_status = "Executor has no queue_on_teleport()"
        return false
    end
    local source, read_error = executor_read_file(SCRIPT_FILE)
    if not source then
        source = executor_read_file("workspace/" .. SCRIPT_FILE)
    end
    if not source then
        rejoin_status = "Save script as " .. SCRIPT_FILE .. " in executor files first"
        return false
    end
    local ok, err = pcall(queue_fn, source)
    if not ok then
        rejoin_status = "Queue failed: " .. tostring(err)
        return false
    end
    reexecute_queued = true
    rejoin_status = "Script queued for next teleport"
    return true
end

local function find_disconnect_prompt()
    local roots = { CoreGui }
    if gui_parent ~= CoreGui then table.insert(roots, gui_parent) end
    local disconnect_visible = false
    for _, root in ipairs(roots) do
        local ok, descendants = pcall(function() return root:GetDescendants() end)
        if ok then
            for _, object in ipairs(descendants) do
                if is_text_object(object) and is_visible(object) then
                    local text = key_of(object.Text)
                    if string.find(text, "disconnected", 1, true)
                        or string.find(text, "connection lost", 1, true)
                        or string.find(text, "failed to connect", 1, true)
                        or string.find(text, "error code", 1, true) then
                        disconnect_visible = true
                    end
                end
            end
            for _, object in ipairs(descendants) do
                if (object:IsA("TextButton") or object:IsA("ImageButton"))
                    and object.Active and is_visible(object) then
                    local text = object:IsA("TextButton") and key_of(object.Text) or ""
                    local path = string.lower(object_path(object) .. "." .. object.Name)
                    local exact_reconnect = text == "reconnect" or text == "try again"
                        or text == "retry" or string.find(path, "reconnect", 1, true) ~= nil
                    local error_context = string.find(path, "error", 1, true)
                        or string.find(path, "disconnect", 1, true)
                        or disconnect_visible
                    if exact_reconnect and error_context then
                        return object, true
                    end
                end
            end
        end
    end
    return nil, disconnect_visible
end

-- Reconnect detection only interacts with Roblox's explicit visible reconnect / retry UI.
task.spawn(function()
    while alive do
        if state.auto_rejoin or state.auto_reexecute then
            local ok, control, error_visible = pcall(function()
                local found, visible = find_disconnect_prompt()
                return found, visible
            end)
            if ok then
                -- pcall returns: success, control, error_visible
                local reconnect_control = control
                local has_error = error_visible
                if has_error and state.auto_reexecute then
                    queue_script_reexecution()
                elseif not has_error then
                    reexecute_queued = false
                end
                if has_error and state.auto_rejoin and reconnect_control
                    and (os.clock() - last_rejoin_attempt) >= 12 then
                    last_rejoin_attempt = os.clock()
                    rejoin_status = "Clicking Roblox reconnect control..."
                    pcall(function() reconnect_control:Activate() end)
                elseif has_error and state.auto_rejoin then
                    rejoin_status = "Disconnect detected; waiting for reconnect control"
                end
            end
        end
        task.wait(1.25)
    end
end)

-- Auto Ready worker.
task.spawn(function()
    while alive do
        if state.auto_ready then
            local ok, err = pcall(scan_ready_controls)
            if not ok then
                ready_status = "Scan error: " .. tostring(err)
            end
        end
        task.wait(0.45)
    end
end)

-- Minimize / restore icon.
local mini_logo_ring = create("Frame", {
    Name = "SmoothXLogoRing", Position = UDim2.fromOffset(14, 16), Size = UDim2.fromOffset(44, 44),
    BackgroundColor3 = COLORS.accent, BorderSizePixel = 0, Visible = false
}, screen)
corner(mini_logo_ring, 50)
local mini_logo = create("TextButton", {
    Name = "SmoothXLogo", Position = UDim2.fromOffset(3, 3), Size = UDim2.fromOffset(38, 38),
    BackgroundColor3 = Color3.fromRGB(3, 7, 14), BorderSizePixel = 0, Text = "S",
    Font = Enum.Font.GothamBlack, TextSize = 22, TextColor3 = COLORS.accent, AutoButtonColor = false
}, mini_logo_ring)
corner(mini_logo, 50)

local function minimize_window()
    window.Visible = false
    mini_logo_ring.Visible = true
end
local function restore_window()
    window.Visible = true
    mini_logo_ring.Visible = false
end
minimize.MouseButton1Click:Connect(minimize_window)
mini_logo.MouseButton1Click:Connect(restore_window)

local original_size = UDim2.fromOffset(580, 430)
local enlarged_size = UDim2.fromOffset(650, 480)
local is_enlarged = false
window.Size = original_size
maximize.MouseButton1Click:Connect(function()
    is_enlarged = not is_enlarged
    window.Size = is_enlarged and enlarged_size or original_size
    maximize.Text = is_enlarged and "❐" or "□"
    maximize.TextColor3 = is_enlarged and COLORS.accent or Color3.fromRGB(170, 170, 170)
    update_scale()
end)

local confirmation_overlay = create("Frame", {
    Name = "ConfirmationOverlay", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0),
    BackgroundTransparency = 0.42, BorderSizePixel = 0, Visible = false, Active = true, ZIndex = 20
}, screen)
local confirmation_box = create("Frame", {
    Name = "ConfirmationBox", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(300, 158), BackgroundColor3 = Color3.fromRGB(37, 39, 40), BorderSizePixel = 0, ZIndex = 21
}, confirmation_overlay)
corner(confirmation_box, 10)
stroke(confirmation_box, COLORS.accent, 1.5, 0.18)
create("TextLabel", {
    Position = UDim2.fromOffset(16, 15), Size = UDim2.new(1, -32, 0, 31), BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold, Text = "Are you sure?", TextSize = 19,
    TextColor3 = COLORS.text, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 22
}, confirmation_box)
create("TextLabel", {
    Position = UDim2.fromOffset(16, 49), Size = UDim2.new(1, -32, 0, 28), BackgroundTransparency = 1,
    Font = Enum.Font.Gotham, Text = "Turn off SmoothX UI and stop all features?", TextSize = 12,
    TextColor3 = COLORS.muted, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 22
}, confirmation_box)
local no_button = create("TextButton", {
    Position = UDim2.fromOffset(20, 99), Size = UDim2.fromOffset(118, 40), BackgroundColor3 = Color3.fromRGB(61, 64, 66),
    BorderSizePixel = 0, Font = Enum.Font.GothamBold, Text = "No", TextSize = 14,
    TextColor3 = COLORS.text, ZIndex = 22
}, confirmation_box)
corner(no_button, 7)
local yes_button = create("TextButton", {
    Position = UDim2.fromOffset(162, 99), Size = UDim2.fromOffset(118, 40), BackgroundColor3 = COLORS.accent2,
    BorderSizePixel = 0, Font = Enum.Font.GothamBold, Text = "Yes", TextSize = 14,
    TextColor3 = Color3.fromRGB(5, 20, 27), ZIndex = 22
}, confirmation_box)
corner(yes_button, 7)

close_button.MouseButton1Click:Connect(function()
    confirmation_overlay.Visible = true
end)
no_button.MouseButton1Click:Connect(function()
    confirmation_overlay.Visible = false
end)

yes_button.MouseButton1Click:Connect(function()
    save_config()
    save_detected_categories()
    alive = false
    if viewport_connection then viewport_connection:Disconnect() end
    if camera_connection then camera_connection:Disconnect() end
    if input_changed_connection then input_changed_connection:Disconnect() end
    if performance_connection then performance_connection:Disconnect() end
    for _, connection in ipairs(cache_connections) do
        pcall(function() connection:Disconnect() end)
    end
    screen:Destroy()
end)

-- Drag window from the title bar.
local dragging = false
local drag_start
local start_position
title_bar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        drag_start = input.Position
        start_position = window.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)

input_changed_connection = UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - drag_start
        window.Position = UDim2.new(
            start_position.X.Scale, start_position.X.Offset + delta.X,
            start_position.Y.Scale, start_position.Y.Offset + delta.Y
        )
    end
    if fps_dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - fps_drag_start
        floating_performance.Position = UDim2.new(
            fps_panel_start.X.Scale, fps_panel_start.X.Offset + delta.X,
            fps_panel_start.Y.Scale, fps_panel_start.Y.Offset + delta.Y
        )
    end
end)

select_navigation(1)
toggle_text("auto_write")
toggle_text("auto_write_fast")
toggle_text("auto_play")
toggle_text("auto_ready")
toggle_text("show_fps_ping")
toggle_text("auto_rejoin")
toggle_text("auto_reexecute")
refresh_ui()

floating_performance.Visible = state.show_fps_ping
save_config()
save_detected_categories()
refresh_ui()
print("SmoothX Name Them All | Loaded | Config JSON / Category JSON / Auto Rejoin / Auto Re-Execute / FPS & Ping")
