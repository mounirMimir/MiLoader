--!nolint LocalShadow
--!strict

export type PredicateFn<T> = (T) -> boolean
export type WrapperFn = <A..., R...>(callback: (A...) -> R..., A...) -> any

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

	local method = (result :: any)[methodName]

	if typeof(method) ~= "function" then
		return
	end

	local methodTimeoutThread =
		task.delay(10, warn, `Infinite yield possible for function {methodName} in {item:GetFullName()}`)

	xpcall(method, errorHandler, result)

	if coroutine.status(methodTimeoutThread) ~= "dead" then
		task.cancel(methodTimeoutThread)
	end
end

local function ForEach<T, U...>(
	list: { T },
	callback: (T, U...) -> (),
	predicateFn: PredicateFn<T>?,
	wrapper: WrapperFn?,
	...: U...
)
	-- decide once, outside the loop, what "run" means
	local run: (item: T, U...) -> () = if wrapper
		then function(item, ...)
			wrapper(callback, item, ...)
		end
		else callback

	for _, item in list do
		if typeof(item) ~= "Instance" or not (item :: any):IsA("ModuleScript") then
			warn(`Expected ModuleScript Got {typeof(item)}`)
			continue
		end

		if predicateFn and not predicateFn(item) then
			continue
		end

		run(item, ...)
	end
end

local Loader = {}

function Loader.LoadDescendants(instance: Instance, methodName: string, predicateFn: PredicateFn<ModuleScript>?)
	Loader.LoadList(instance:QueryDescendants("ModuleScript"), methodName, predicateFn)
end

function Loader.LoadList(list: { ModuleScript }, methodName: string, predicateFn: PredicateFn<ModuleScript>?)
	ForEach(list, LoadModuleAsync, predicateFn, task.spawn, methodName)
end

function Loader.LoadDescendantsAsync(instance: Instance, methodName: string, predicateFn: PredicateFn<ModuleScript>?)
	Loader.LoadListAsync(instance:QueryDescendants("ModuleScript"), methodName, predicateFn)
end

function Loader.LoadListAsync(list: { ModuleScript }, methodName: string, predicateFn: PredicateFn<ModuleScript>?)
	ForEach(list, LoadModuleAsync, predicateFn, nil, methodName)
end

return Loader
