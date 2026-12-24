defmodule Jido.Character.RendererConfigTest do
  # Changes global application config, so it cannot run concurrently.
  use ExUnit.Case, async: false

  alias Jido.Character.Test.CustomRendererCharacter
  alias Jido.Character.Test.SimpleCharacter

  defmodule GlobalRenderer do
    @behaviour Jido.Character.Renderer

    @impl true
    def to_system_prompt(char, opts), do: "global:#{char.name}:#{inspect(opts)}"
  end

  setup do
    Application.put_env(:jido_character, Jido.Character.Renderer,
      renderer: GlobalRenderer,
      renderer_opts: [tone: :global]
    )

    on_exit(fn -> Application.delete_env(:jido_character, Jido.Character.Renderer) end)
  end

  test "module without a renderer uses the global renderer" do
    {:ok, char} = SimpleCharacter.new()

    assert SimpleCharacter.to_system_prompt(char) == "global:Simple:[tone: :global]"

    assert %ReqLLM.Context{messages: [message]} = SimpleCharacter.to_context(char)
    assert [%{text: "global:Simple:[tone: :global]"}] = message.content
  end

  test "module renderer outranks the global renderer" do
    {:ok, char} = CustomRendererCharacter.new()

    assert CustomRendererCharacter.to_system_prompt(char) == "Module: CustomRendered"
  end

  test "per-call renderer outranks the global renderer" do
    {:ok, char} = SimpleCharacter.new()

    assert SimpleCharacter.to_system_prompt(char, renderer: Jido.Character.Context.Renderer) =~
             "# Character: Simple"
  end
end
