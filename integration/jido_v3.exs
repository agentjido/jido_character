# To test a newer Jido v3 release, replace the Hex version below and rerun
# elixir integration/jido_v3.exs. Resolve from scratch so local edits to the
# checkout's dependency requirements cannot be hidden by Mix.install's cache.
Mix.install(
  [
    {:jido, "3.0.0-beta.3"},
    {:jido_character, path: Path.expand("..", __DIR__)}
  ],
  force: true
)

ExUnit.start()

defmodule JidoV3ConsumerTest do
  use ExUnit.Case

  test "Jido v3 accepts the character context unchanged" do
    {:ok, character} = Jido.Character.new(%{name: "Ada"})
    context = Jido.Character.to_context(character)

    assert {:ok, %Jido.AI.Context{request: %{context: ^context}}} = Jido.AI.Context.new(context)
  end
end
