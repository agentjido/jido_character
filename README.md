# Jido Character

[![Hex.pm](https://img.shields.io/hexpm/v/jido_character.svg)](https://hex.pm/packages/jido_character)
[![Hex Docs](https://img.shields.io/badge/hex-docs-lightgreen.svg)](https://hexdocs.pm/jido_character/)
[![CI](https://github.com/agentjido/jido_character/actions/workflows/ci.yml/badge.svg)](https://github.com/agentjido/jido_character/actions/workflows/ci.yml)
[![License](https://img.shields.io/hexpm/l/jido_character.svg)](https://github.com/agentjido/jido_character/blob/main/LICENSE)
[![Ecosystem](https://img.shields.io/badge/ecosystem-jido.run-0ea5e9.svg)](https://jido.run/ecosystem)
[![Discord](https://img.shields.io/badge/discord-join-5865F2.svg?logo=discord&logoColor=white)](https://jido.run/discord)

Jido Character is an Elixir library for developers who give an LLM agent a
persona. It keeps the character's identity, personality, voice, memories,
knowledge and instructions in one validated map, and renders that map into a
system prompt or a ReqLLM context. You change the persona by updating data,
not by editing prompt strings.

Jido Character does not require Jido. It depends on ReqLLM for its context
type, and Jido AI agents accept the contexts it builds.
[Documentation](https://hexdocs.pm/jido_character/) · [Jido ecosystem](https://jido.run/ecosystem)

> **Status:** This README documents 1.0.0, the current Hex release. Install it
> from Hex. The `main` branch has unreleased changes, so if you depend on it
> from Git, read its module docs instead of this page.

## Why Jido Character?

A persona written as a prompt string mixes facts, tone and rules in free text.
Nothing checks it, every change means editing and re-testing the string, and
switching prompt formats means rewriting it. Jido Character stores the persona
as structured data and renders the prompt from it:

- **Validated persona data.** Zoi schemas reject bad values, such as an
  intensity above 1.0, with an error that names the field. See
  [Update a character during a conversation](#update-a-character-during-a-conversation).
- **Immutable updates with a version.** Every change returns a new map and
  increments `version`, so you can keep or compare earlier states. Shown in the
  same example.
- **Reusable templates.** A module holds a character's defaults and gets the
  whole API. See [Define a reusable character module](#define-a-reusable-character-module).
- **A prompt for any model.** One call returns a Markdown system prompt or a
  `ReqLLM.Context`. See the [Quick start](#quick-start) and
  [Send a character to a model with ReqLLM](#send-a-character-to-a-model-with-reqllm).
- **Memories that fade.** Simulated time ages the character and decays its
  memories. See [Age a character and let memories fade](#age-a-character-and-let-memories-fade).
- **Your formats and storage.** Swap in your own renderer or persistence
  adapter, or export to RDF and JSON-LD. See
  [Render a character in your own format](#render-a-character-in-your-own-format)
  and the three examples after it.

## Installation

Jido Character requires Elixir 1.17 or later. Add it to `deps/0` in `mix.exs`:

```elixir
def deps do
  [
    {:jido_character, "~> 1.0"}
  ]
end
```

Run `mix deps.get`. There is nothing to configure and no process to start.

## Quick start

This example creates a character, adds knowledge and an instruction, and prints
the system prompt it renders. It runs locally with no API key. Save it as
`quickstart.exs` in your project and run `mix run quickstart.exs`.

```elixir
{:ok, bob} =
  Jido.Character.new(%{
    name: "Bob",
    identity: %{role: "Technical advisor", background: "15 years in software"},
    personality: %{traits: ["analytical", "patient"], values: ["clarity", "accuracy"]},
    voice: %{tone: :professional, style: "Concise and precise"}
  })

{:ok, bob} = Jido.Character.add_knowledge(bob, "Expert in Elixir", category: "skills")
{:ok, bob} = Jido.Character.add_instruction(bob, "Always explain your reasoning")

IO.puts(Jido.Character.to_system_prompt(bob))
```

It prints:

```text
# Character: Bob

## Identity

- Role: Technical advisor
- Background: 15 years in software

## Personality

Traits: analytical, patient

Values: clarity, accuracy

## Voice

Tone: Professional
Style: Concise and precise

## Knowledge

- Expert in Elixir (skills)

## Instructions

- Always explain your reasoning
```

`new/1` generated an `id`, set `created_at` and `updated_at`, and validated
the map. Each helper call returned a new map, so `bob.version` is now 3. Use
`Jido.Character.to_context(bob)` instead to get the same prompt as the system
message of a `ReqLLM.Context`.

## What a character holds

A character is a plain Elixir map, not a struct. `new/1` and `update/2`
validate it against `Jido.Character.Schema`, and nested sections come back as
small structs such as `%Jido.Character.Schema.Identity{}`. Every field except
`id` is optional:

| Field | Contents and limits |
| --- | --- |
| `id` | String. `new/1` generates a UUIDv7 when you leave it out. |
| `name`, `description` | Strings of at most 100 and 2000 characters. |
| `identity` | `role` (200 chars), `age` (non-negative integer or a string such as `"30s"`), `background` (2000 chars), `facts` (list of strings). |
| `personality` | `traits`, `values` and `quirks`, each at most 10. A trait is a plain string or a map with a `name` and an `intensity` from 0.0 to 1.0 (default 0.5). |
| `voice` | `tone`: `:formal`, `:casual` (default), `:playful`, `:serious`, `:warm`, `:cold`, `:professional` or `:friendly`. `vocabulary`: `:simple`, `:technical`, `:academic`, `:conversational` or `:poetic`. `style` (500 chars) and up to 20 `expressions`. |
| `memory` | `entries` and a `capacity` (default 100). Each entry has `content`, `importance` (default 0.5), `decay_rate` (default 0.1), an optional `category` and `timestamp`. |
| `knowledge` | Permanent facts: `content`, optional `category` and `importance`. They never decay. |
| `instructions` | List of strings rendered as rules in the prompt. |
| `extensions` | Any map, for your own data. The built-in renderer ignores it. |
| `version`, `created_at`, `updated_at` | Set by `new/1`; `update/2` and every helper increment `version` and refresh `updated_at`. |

`update/2` deep merges nested maps, so `%{identity: %{role: "Mentor"}}` keeps
the other identity fields, while lists are replaced. When adding memories goes
past `capacity`, the oldest entries are dropped.

The built-in Markdown renderer includes a section only when it has content. It
lists at most 10 memories, and only those with an importance of 0.5 or more.

## Examples

Each example runs against 1.0.0 in a project that depends on
`:jido_character`. Save the code as a script and run it with
`mix run <file>`. Only the ReqLLM example calls an external service.

### Update a character during a conversation

The `add_*` helpers append to one field and accept a single item or a list.
Each returns `{:ok, character}` with `version` incremented, or the validation
errors. This example has no side effects.

```elixir
{:ok, bob} = Jido.Character.new(%{name: "Bob", identity: %{role: "Advisor"}})

{:ok, bob} = Jido.Character.add_trait(bob, "curious")
{:ok, bob} = Jido.Character.add_trait(bob, "analytical", intensity: 0.9)
{:ok, bob} = Jido.Character.add_value(bob, ["accuracy", "brevity"])
{:ok, bob} = Jido.Character.add_quirk(bob, "Uses analogies frequently")
{:ok, bob} = Jido.Character.add_expression(bob, "Let me think about that...")
{:ok, bob} = Jido.Character.add_fact(bob, "Has a PhD in Computer Science")
{:ok, bob} = Jido.Character.add_knowledge(bob, "Knows Python", category: "skills", importance: 0.8)
{:ok, bob} = Jido.Character.add_instruction(bob, ["Be concise", "Cite sources"])
{:ok, bob} = Jido.Character.add_memory(bob, "User prefers brief answers", importance: 0.8)

IO.inspect({bob.version, bob.personality.traits})
#=> {10, ["curious", %Jido.Character.Schema.Trait{name: "analytical", intensity: 0.9}]}

{:ok, mentor} = Jido.Character.update(bob, %{identity: %{role: "Mentor"}})
IO.inspect({bob.identity.role, mentor.identity.role, mentor.identity.facts})
#=> {"Advisor", "Mentor", ["Has a PhD in Computer Science"]}

{:error, [error]} = Jido.Character.add_trait(bob, "reckless", intensity: 1.5)
IO.inspect({error.path, error.message})
#=> {[:personality, :traits, 2, :intensity], "too big: must be at most 1"}
```

`bob` still has the role `"Advisor"` after the update, because updates return
a new map. Use `new!/1`, `update!/2` and `evolve!/2` when you prefer an
`ArgumentError` to an error tuple. The
[`Jido.Character` reference](https://hexdocs.pm/jido_character/Jido.Character.html)
documents each helper.

### Define a reusable character module

`use Jido.Character` turns a module into a character template. Its `new/1`
fills in the module's defaults, and the module gets the same functions as
`Jido.Character`, plus `save/1` and accessors such as `definition/0` and
`defaults/0`. This example has no side effects.

```elixir
defmodule MyApp.Characters.Alice do
  use Jido.Character,
    defaults: %{
      name: "Alice",
      description: "A curious research assistant",
      identity: %{role: "Research Assistant", background: "Former academic"},
      personality: %{traits: [%{name: "curious", intensity: 0.9}, "methodical"]},
      voice: %{tone: :warm, style: "Conversational but precise"}
    }
end

{:ok, alice} = MyApp.Characters.Alice.new()
{:ok, alicia} = MyApp.Characters.Alice.new(%{name: "Alicia"})
IO.inspect({alice.name, alicia.name, alicia.identity.role, alice.id == alicia.id})
#=> {"Alice", "Alicia", "Research Assistant", false}

{:ok, editor} = MyApp.Characters.Alice.new(%{identity: %{role: "Editor"}})
IO.inspect(editor.identity.background)
#=> nil
```

In 1.0.0, a module's `new/1` replaces each top-level default you pass, so the
`identity` override above dropped the default `background`. Pass the whole
nested map when you override one, or update the character after creating it.

The module's functions are overridable, except `definition/0`, `defaults/0`,
`extensions/0`, `adapter/0` and `adapter_opts/0`. `new!/1` does not call an
overridden `new/1`, so override both if you change creation. The
[`Jido.Character.Definition` reference](https://hexdocs.pm/jido_character/Jido.Character.Definition.html)
lists every `use` option.

### Send a character to a model with ReqLLM

`to_context/1` returns a `ReqLLM.Context` whose system message is the
character's prompt. Append the user's message and pass it to any ReqLLM model.

**This example makes a paid request.** It sends the prompt to Anthropic and
bills the key in `ANTHROPIC_API_KEY`, which must be set in the environment.
To use another provider, change the model string and set that provider's key,
as the [ReqLLM documentation](https://hexdocs.pm/req_llm/) describes.

```elixir
{:ok, helper} =
  Jido.Character.new(%{name: "Helper", personality: %{traits: ["helpful", "concise"]}})

context =
  helper
  |> Jido.Character.to_context()
  |> ReqLLM.Context.append(ReqLLM.Context.user("Explain recursion in Elixir in two sentences."))

{:ok, response} = ReqLLM.generate_text("anthropic:claude-haiku-4-5", context)
IO.puts(ReqLLM.Response.text(response))
```

It prints the model's answer, which varies between runs. Without a key,
`generate_text/2` raises `ReqLLM.Error.Invalid.Parameter` naming
`ANTHROPIC_API_KEY`, before any request is sent. To keep
the conversation going, append the reply and the next user message to the same
context.

### Age a character and let memories fade

`evolve/2` advances simulated time. It adds whole years to an integer
`identity.age` and decays every memory with
`importance × (1 - decay_rate)^days`. Memories below 0.05 are removed. Nothing
changes until you call it; pass the time elapsed since the last call. This
example has no side effects.

```elixir
{:ok, ada} =
  Jido.Character.new(%{
    name: "Ada",
    identity: %{age: 30},
    memory: %{
      entries: [
        %{content: "User is learning Elixir", importance: 0.9, decay_rate: 0.02},
        %{content: "User mentioned the weather", importance: 0.3, decay_rate: 0.2},
        %{content: "User's name is Sam", importance: 1.0, decay_rate: 0.0}
      ]
    }
  })

{:ok, month_later} = Jido.Character.evolve(ada, days: 30)
IO.inspect(Enum.map(month_later.memory.entries, &{&1.content, Float.round(&1.importance, 2)}))
#=> [{"User is learning Elixir", 0.49}, {"User's name is Sam", 1.0}]

{:ok, year_later} = Jido.Character.evolve(ada, years: 1)
IO.inspect({month_later.identity.age, year_later.identity.age})
#=> {30, 31}
```

How the three memories decay:

| Memory | Importance | Decay rate | After 7 days | After 30 days |
| --- | --- | --- | --- | --- |
| Important conversation | 0.9 | 0.02 | 0.78 | 0.49 (left out of the prompt) |
| Casual remark | 0.3 | 0.2 | 0.06 | removed |
| Permanent fact | 1.0 | 0.0 | 1.0 | 1.0 |

Thirty days does not add a year, and each call counts only its own whole
years. Pass `age?: false` or `memory?: false` to skip either part, and
`memory_prune_below: nil` to keep faded memories. The
[`evolve/2` reference](https://hexdocs.pm/jido_character/Jido.Character.html#evolve/2)
lists every option.

### Render a character in your own format

A renderer implements `Jido.Character.Renderer`. `to_system_prompt/2` is
required; when you leave out `to_context/2`, Jido Character wraps the prompt
in a `ReqLLM.Context` for you. This example has no side effects.

```elixir
defmodule MyApp.JSONRenderer do
  @behaviour Jido.Character.Renderer

  @impl true
  def to_system_prompt(character, opts) do
    Jason.encode!(
      %{name: character.name, role: character.identity.role, rules: character.instructions},
      pretty: Keyword.get(opts, :pretty, false)
    )
  end
end

defmodule MyApp.Characters.APIBot do
  use Jido.Character,
    defaults: %{name: "APIBot", identity: %{role: "API assistant"}},
    renderer: MyApp.JSONRenderer
end

bot = MyApp.Characters.APIBot.new!(%{instructions: ["Answer in JSON"]})

IO.puts(MyApp.Characters.APIBot.to_system_prompt(bot))
#=> {"name":"APIBot","role":"API assistant","rules":["Answer in JSON"]}

IO.puts(Jido.Character.to_system_prompt(bot, renderer: MyApp.JSONRenderer, renderer_opts: [pretty: true]))
IO.puts(Jido.Character.to_system_prompt(bot) |> String.split("\n") |> hd())
#=> # Character: APIBot
```

The first call uses the module's renderer. The second passes a renderer per
call and prints the same JSON, indented. The third uses the built-in Markdown
renderer, because `Jido.Character` doesn't know about the module's setting.

To change the default for the direct `Jido.Character` API across your
application, set it in `config/config.exs`:

```elixir
import Config

config :jido_character, Jido.Character.Renderer,
  renderer: MyApp.JSONRenderer,
  renderer_opts: [pretty: true]
```

In 1.0.0 the renderer is chosen in this order. For the direct API: the
`:renderer` option, then the application config, then the Markdown renderer.
For a character module: the `:renderer` option, then the module's `renderer:`
setting, then the Markdown renderer; the application config's `renderer` does
not apply, but its `renderer_opts` are merged under the module's. The
[`Jido.Character.Renderer` reference](https://hexdocs.pm/jido_character/Jido.Character.Renderer.html)
documents the behaviour.

### Save characters for a session

A character module saves through its `adapter`, which defaults to
`Jido.Character.Persistence.Memory`. That adapter keeps characters in a public
ETS table keyed by module and `id`, so nothing is written to disk. A dedicated
process starts on first use and owns the table. Saved characters survive
the exit of the first caller. If the owner exits, the next call starts with
an empty table. Use this adapter for tests and short-lived sessions.

```elixir
defmodule MyApp.Characters.Bot do
  use Jido.Character, defaults: %{name: "Bot"}
end

adapter = MyApp.Characters.Bot.adapter()
definition = MyApp.Characters.Bot.definition()

{:ok, bot} = MyApp.Characters.Bot.new()
{:ok, saved} = MyApp.Characters.Bot.save(bot)
{:ok, loaded} = adapter.get(definition, saved.id)
IO.inspect({adapter, loaded == saved})
#=> {Jido.Character.Persistence.Memory, true}

:ok = adapter.delete(definition, saved.id)
IO.inspect(adapter.get(definition, saved.id))
#=> {:error, :not_found}
```

Only `save/1` is generated on the module, so call `get/2` and `delete/2` on the
adapter, as above. The
[`Jido.Character.Persistence.Memory` reference](https://hexdocs.pm/jido_character/Jido.Character.Persistence.Memory.html)
also documents `clear_all/0` for resetting the table in tests.

### Store characters with your own adapter

For durable storage, implement the three callbacks of
`Jido.Character.Persistence.Adapter`. Each receives the module's
`%Jido.Character.Definition{}`, which carries the `adapter_opts` you set in
`use`. This adapter writes one file per character to the directory in its
options. **Running it creates `tmp/characters` in your project**; delete it
when you are done.

```elixir
defmodule MyApp.FileAdapter do
  @behaviour Jido.Character.Persistence.Adapter

  @impl true
  def save(definition, character) do
    File.mkdir_p!(definition.adapter_opts[:dir])
    File.write!(path(definition, character.id), :erlang.term_to_binary(character))
    {:ok, character}
  end

  @impl true
  def get(definition, id) do
    case File.read(path(definition, id)) do
      {:ok, binary} -> {:ok, :erlang.binary_to_term(binary)}
      {:error, :enoent} -> {:error, :not_found}
    end
  end

  @impl true
  def delete(definition, id), do: File.rm(path(definition, id))
  defp path(definition, id), do: Path.join(definition.adapter_opts[:dir], id <> ".bin")
end

defmodule MyApp.Archivist do
  use Jido.Character, adapter: MyApp.FileAdapter, adapter_opts: [dir: "tmp/characters"]
end

{:ok, saved} = MyApp.Archivist.save(MyApp.Archivist.new!())
IO.inspect(MyApp.FileAdapter.get(MyApp.Archivist.definition(), saved.id) == {:ok, saved})
#=> true
```

The file holds the whole character, so `get/2` returns it unchanged. `get/2`
must return `{:error, :not_found}` for an unknown `id`, and `delete/2` returns
`:ok` or an error tuple. The
[`Jido.Character.Persistence.Adapter` reference](https://hexdocs.pm/jido_character/Jido.Character.Persistence.Adapter.html)
documents the callbacks.

### Export a character as RDF or JSON-LD

`Jido.Character.Ontology.Renderer` publishes the character schema as an OWL
ontology and a character as RDF or JSON-LD, for knowledge graphs and semantic
web tools. This example has no side effects.

```elixir
{:ok, ada} = Jido.Character.new(%{id: "ada", name: "Ada", identity: %{role: "Mentor"}})

alias Jido.Character.Ontology.Renderer, as: Ontology

IO.puts(Ontology.to_rdf(ada, format: :turtle))
IO.inspect(Map.take(Ontology.to_jsonld(ada), ["@id", "@type", "name"]))
#=> %{"@id" => "http://jido.ai/character#character/ada", "@type" => "Character", "name" => "Ada"}

IO.puts(String.slice(Ontology.to_owl(), 0, 38))
#=> <?xml version="1.0" encoding="UTF-8"?>
```

The first call prints Turtle triples for the character and its identity,
starting with `@prefix : <http://jido.ai/character#> .`. `to_jsonld/2` returns
a JSON-LD map, and `to_owl/1` returns the schema as RDF/XML. N-Triples is the
default `to_rdf/2` format. The default namespace is `http://jido.ai/character#`;
pass `namespace: "https://example.com/ns#"` to use your own. The
[`Jido.Character.Ontology.Renderer` reference](https://hexdocs.pm/jido_character/Jido.Character.Ontology.Renderer.html)
lists the classes and properties.

## When to use something else

- Use [Jido Memory](https://hex.pm/packages/jido_memory) when an agent needs
  to store and search many memories in a backing store at runtime. A Jido
  Character memory is a short list that lives in the character map and is
  rendered into the prompt.
- If your persona is one fixed prompt that never changes per user or over
  time, a string constant is simpler. Choose Jido Character when the persona
  is assembled from data, changes during a conversation, or is shared by
  several characters.

## Documentation

- [`Jido.Character`](https://hexdocs.pm/jido_character/Jido.Character.html)
  documents creating, updating, rendering and evolving characters.
- [`Jido.Character.Schema`](https://hexdocs.pm/jido_character/Jido.Character.Schema.html)
  links the schema module for each section of a character.
- [`Jido.Character.Renderer`](https://hexdocs.pm/jido_character/Jido.Character.Renderer.html)
  covers writing and configuring a custom renderer.
- [`Jido.Character.Persistence.Adapter`](https://hexdocs.pm/jido_character/Jido.Character.Persistence.Adapter.html)
  covers writing a storage adapter.
- [ReqLLM](https://hexdocs.pm/req_llm/) shows how to send a context to a model
  and configure provider keys.

## Versions and support

- **Current release:** 1.0.0, installed with `{:jido_character, "~> 1.0"}`.
  Jido Character follows [Semantic Versioning](https://semver.org/), so 1.x
  releases keep this API.
- **Elixir and OTP:** 1.0.0 requires Elixir 1.17 or later. Its CI ran Elixir
  1.18 and 1.19 on OTP 27 and 28.
- **Fixes:** 1.x is the only release line. Fixes land on `main` and ship in
  the next 1.x release.
- **Security:** 1.0.x receives security fixes. Report a vulnerability through
  [GitHub private vulnerability reporting](https://github.com/agentjido/jido_character/security/advisories/new),
  not a public issue. The
  [security policy](https://github.com/agentjido/jido_character/blob/main/SECURITY.md)
  explains what to include and what happens next.
- **Changes:** release notes are in the
  [changelog](https://hexdocs.pm/jido_character/changelog.html).

## Community and contributing

- [Join the Jido Discord](https://jido.run/discord)
- [Report an issue](https://github.com/agentjido/jido_character/issues)
- [Contributing](https://github.com/agentjido/jido_character/blob/main/CONTRIBUTING.md)
  covers development setup, tests and the quality checks.

## License

Jido Character is released under the
[Apache License 2.0](https://github.com/agentjido/jido_character/blob/main/LICENSE).
