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

  describe "module renderer options (#54, #58)" do
    defmodule OptsRenderer do
      @behaviour Jido.Character.Renderer

      @impl true
      def to_system_prompt(_char, opts), do: inspect(Enum.sort(opts))
    end

    defmodule OptsCharacter do
      @moduledoc false
      use Jido.Character,
        defaults: %{name: "Opts"},
        renderer: Jido.Character.RendererConfigTest.OptsRenderer,
        renderer_opts: [format: :compact, depth: 1]
    end

    test "per-call renderer_opts merge over the module's" do
      {:ok, char} = OptsCharacter.new()

      assert OptsCharacter.to_system_prompt(char, renderer_opts: [depth: 2]) ==
               inspect(depth: 2, format: :compact, tone: :global)
    end

    test "a per-call renderer does not receive the module's renderer_opts" do
      {:ok, char} = OptsCharacter.new()

      assert SimpleCharacter.to_system_prompt(char, renderer: OptsRenderer) == inspect(tone: :global)
      assert OptsCharacter.to_system_prompt(char, renderer: GlobalRenderer) == "global:Opts:[tone: :global]"
    end

    test "renderer/0 reports the renderer the module uses" do
      assert SimpleCharacter.renderer() == GlobalRenderer
      assert OptsCharacter.renderer() == OptsRenderer
    end
  end
end
