--!nolint LocalShadow
--!strict

type PredicateFn = (ms: ModuleScript) -> boolean

local function errorHandler(err)
	local trace = debug.traceback(err, 5)
	warn("Caught an error! Stack trace:\n" .. trace)
	return err
end

local function LoadModuleAsync(item: ModuleScript, methodName: string)
	local timeoutThread = task.delay(10, warn, `Infinite yield possible while loading '{item:GetFullName()}'`)
	local ok, result = xpcall(require, errorHandler, item)

	if coroutine.status(timeoutThread) ~= "dead" then
		task.cancel(timeoutThread)
	end

	if not ok or typeof(result) ~= "table" then
		return
	end

	local method = result[methodName]

	if typeof(method) ~= "function" then
		return
	end

	local timeoutThread =
		task.delay(10, warn, `Infinite yield possible for function {methodName} in {item:GetFullName()}`)

	xpcall(method, errorHandler, result)

	if coroutine.status(timeoutThread) ~= "dead" then
		task.cancel(timeoutThread)
	end
end

local Loader = {}

function Loader.LoadDescendants(instance: Instance, methodName: string, PredicateFn: PredicateFn?)
	Loader.LoadList(instance:QueryDescendants("ModuleScript"), methodName, PredicateFn)
end

function Loader.LoadList(list: { ModuleScript }, methodName: string, PredicateFn: PredicateFn?)
	for _, item in list do
		if typeof(item) ~= "Instance" and not item:IsA("ModuleScript") then
			warn(`Expected ModuleScript Got {typeof(item)}`)
			continue
		end

		if PredicateFn and not PredicateFn(item) then
			continue
		end

		task.spawn(LoadModuleAsync, item, methodName)
	end
end

return Loader
