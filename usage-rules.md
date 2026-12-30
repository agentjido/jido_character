# Jido Character Usage Rules

Rules for agents and developers writing code that uses `jido_character`.

## Characters are validated maps

- A character is a plain map, not a struct. Nested `identity`, `personality`,
  `voice`, `memory` and `knowledge` entries become `Jido.Character.Schema.*`
  structs after validation.
- Create characters with `Jido.Character.new/1`. It generates the `id`,
  sets `created_at` and `updated_at`, and starts `version` at 1.
- `Jido.Character.validate/1` only validates. It requires an `id` and does not
  set timestamps.
- Functions return `{:ok, character}` or `{:error, [Zoi.Error.t()]}`. Use the
  `!` variants (`new!/1`, `update!/2`, `evolve!/2`) only when a raise is the
  desired failure mode; they raise `ArgumentError`.

## Updates are immutable

- `Jido.Character.update/2` returns a new map. Keep the returned character;
  the original is unchanged.
- Nested maps are deep merged. Lists are replaced, so use the helpers below
  to append.
- Every update increments `version` and refreshes `updated_at`. The `id` and
  `created_at` never change.

## Use helpers to append to lists

- `add_knowledge/3`, `add_instruction/2`, `add_memory/3`, `add_trait/3`,
  `add_value/2`, `add_quirk/2`, `add_expression/2` and `add_fact/2` append
  instead of replacing. Each accepts a string, a map where the field takes
  maps, or a list.
- `add_memory/3` drops the oldest entries when the memory `capacity`
  (default 100) is exceeded.
- Schema limits still apply after appending, for example at most 10 traits,
  values or quirks and at most 20 voice expressions. An append past a limit
  returns `{:error, errors}`.

## Evolve with time deltas

- `Jido.Character.evolve/2` takes the time since the last call, as `days:`
  and `years:`. It ages an integer `identity.age` by whole years and decays
  memory importance as `importance * (1 - decay_rate) ^ days`.
- Set `identity.age_days` to 0 to carry partial years between calls. Each
  365 days adds one year. Save the remaining days with the character.
  The value must be at least 0 and less than 365. If it is absent or nil,
  each call counts only whole years. Use `age?: false` to pause both fields.
- Memories below `memory_prune_below` (default 0.05) are removed. Pass
  `memory_prune_below: nil` to keep them.

## Module-based characters

- `use Jido.Character, defaults: %{...}` generates `new/1`, `update/2`,
  `to_context/2`, `save/1` and the helpers. `new/1` deep merges the given
  attributes over `defaults`, like `update/2`.
- Keys a nested section does not define, such as `%{identity: %{rol: "x"}}`,
  are ignored rather than rejected, in `new/1` and `update/2` alike. Check
  spelling against the `Jido.Character.Schema.*` structs.
- `save/1` calls the configured `adapter` (default
  `Jido.Character.Persistence.Memory`, an ETS table with a dedicated owner).
  The data is lost when the owner exits. Read back with `adapter().get(definition(), id)`.
- Custom adapters implement `save/2`, `get/2` and `delete/2` from
  `Jido.Character.Persistence.Adapter`.

## Rendering

- `Jido.Character.to_system_prompt/2` returns a Markdown string.
  `Jido.Character.to_context/2` returns a `ReqLLM.Context` with one system
  message.
- Choose a renderer with the `:renderer` option, the module's `renderer:`
  setting or `config :jido_character, Jido.Character.Renderer, renderer: ...`.
  Only `:renderer_opts` reach the renderer. Per-call `renderer_opts` merge
  over the module's; a per-call renderer does not receive the module's
  `renderer_opts`.

## Jido v3 applications

Jido v3 includes AI, actions and signals. Do not add the separate `jido_ai`, `jido_action` or `jido_signal` packages to the same dependency graph. Pass the character's ReqLLM context directly to `Jido.AI.Context.new/1` without calling a model:

```elixir
{:ok, character} = Jido.Character.new(%{name: "Ada"})
context = Jido.Character.to_context(character)
{:ok, ai_context} = Jido.AI.Context.new(context)
```
