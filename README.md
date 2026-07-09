# MiLoader

A simple Luau utility for loading ModuleScripts and calling a specified method on them.

## Features

- Load ModuleScripts from a folder or list
- Automatically require modules
- Call initialization methods
- Optional module filtering

## Usage

```lua
local ModuleLoader = require(path.To.ModuleLoader)

ModuleLoader.LoadDescendants(folder, "Init")