--!nolint LocalShadow
type PredicateFn = (ms: ModuleScript) -> boolean

const function LoadModuleAsync(item: ModuleScript, methodName: string)
	local timeoutThread = task.delay(10, warn, `Infinite yield possible while loading '{item:GetFullName()}'`)
	local ok, result: unknown = pcall(require, item)

	if coroutine.status(timeoutThread) ~= "dead" then
		task.cancel(timeoutThread)
	end

	if not ok then
		warn(result)
		return
	end

	if type(result) ~= "table" then
		return
	end

	local method: unknown = result[methodName]

	if typeof(method) ~= "function" then
		return
	end

	local timeoutThread =
		task.delay(10, warn, `Infinite yield possible for the function {methodName} in '{item:GetFullName()}'`)
	local ok, result = pcall(method, result)

	if coroutine.status(timeoutThread) ~= "dead" then
		task.cancel(timeoutThread)
	end

	if not ok then
		warn(result)
	end
end

const Loader = {}

function Loader.LoadDescendants(instance: Instance, methodName: string, PredicateFn: PredicateFn?)
	Loader.LoadList(instance:QueryDescendants("ModuleScript"), methodName, PredicateFn)
end

function Loader.LoadList(list: { Instance }, methodName: string, PredicateFn: PredicateFn?)
	for _, item in list do
		if typeof(item) ~= "Instance" then
			warn(`found {typeof(item)} expected Instance`)
			continue
		end

		if not item:IsA("ModuleScript") then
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
