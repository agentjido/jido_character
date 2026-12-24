defmodule Jido.Character.PerfTest do
  # Run with `mix test --only load` or `mix test --only bench`.
  use ExUnit.Case, async: true

  alias Jido.Character

  @tag :load
  test "memory stays bounded after many additions" do
    {:ok, char} = Character.new(%{name: "Loaded", memory: %{capacity: 100}})

    char =
      Enum.reduce(1..1_000, char, fn i, acc ->
        {:ok, acc} = Character.add_memory(acc, "event #{i}")
        acc
      end)

    assert length(char.memory.entries) == 100
    assert hd(char.memory.entries).content == "event 901"
    assert List.last(char.memory.entries).content == "event 1000"
    assert char.version == 1_001
  end

  @tag :bench
  test "renders a full character prompt repeatedly" do
    {:ok, char} =
      Character.new(%{
        name: "Bench",
        identity: %{role: "Guide", facts: ["Knows Elixir"]},
        personality: %{traits: ["curious", %{name: "patient", intensity: 0.8}], values: ["clarity"]},
        voice: %{tone: :warm, expressions: ["Let me think..."]},
        knowledge: [%{content: "OTP"}],
        instructions: ["Be concise"]
      })

    prompts = for _ <- 1..1_000, do: Character.to_system_prompt(char)

    assert prompts |> Enum.uniq() |> length() == 1
    assert hd(prompts) =~ "# Character: Bench"
  end
end
