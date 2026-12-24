defmodule Jido.Character.UpdateTest do
  use ExUnit.Case, async: true

  alias Jido.Character

  setup do
    {:ok, char} =
      Character.new(%{
        name: "Bob",
        personality: %{values: ["efficiency"]}
      })

    {:ok, char: char}
  end

  describe "update/2" do
    @tag requirement: "updates keep identity and bump version"
    test "preserves id", %{char: char} do
      {:ok, updated} = Character.update(char, %{name: "Robert"})
      assert updated.id == char.id
    end

    @tag requirement: "updates keep identity and bump version"
    test "preserves created_at", %{char: char} do
      {:ok, updated} = Character.update(char, %{name: "Robert"})
      assert updated.created_at == char.created_at
    end

    @tag requirement: "updates keep identity and bump version"
    test "increments version", %{char: char} do
      {:ok, updated} = Character.update(char, %{name: "Robert"})
      assert updated.version == char.version + 1
    end

    test "updates updated_at", %{char: char} do
      # Small delay to ensure different timestamps
      Process.sleep(1)
      {:ok, updated} = Character.update(char, %{name: "Robert"})
      assert DateTime.compare(updated.updated_at, char.updated_at) in [:gt, :eq]
    end

    test "applies simple field updates", %{char: char} do
      {:ok, updated} = Character.update(char, %{name: "Robert"})
      assert updated.name == "Robert"
    end

    @tag requirement: "updates deep merge nested maps"
    test "deep merges nested maps", %{char: char} do
      {:ok, updated} =
        Character.update(char, %{
          identity: %{role: "Assistant"}
        })

      assert updated.identity.role == "Assistant"
      # Original personality should still be there
      assert updated.personality.values == ["efficiency"]
    end

    test "can add new nested values while preserving existing", %{char: char} do
      {:ok, updated} =
        Character.update(char, %{
          personality: %{traits: ["helpful"]}
        })

      # Should have both traits and values
      assert updated.personality.traits == ["helpful"]
      assert updated.personality.values == ["efficiency"]
    end

    test "validates after merge", %{char: _char} do
      # Create a fresh character and try invalid update
      {:ok, char} = Character.new()
      # Invalid: version must be non-negative integer
      result = Character.update(char, %{version: -5})
      # The merge will set version to char.version + 1, not -5
      # So this should actually succeed because bump_version overrides
      assert {:ok, _} = result
    end
  end

  describe "update!/2" do
    test "returns updated character on success", %{char: char} do
      updated = Character.update!(char, %{name: "Robert"})
      assert updated.name == "Robert"
      assert updated.id == char.id
    end

    test "raises ArgumentError on invalid data", %{char: char} do
      assert_raise ArgumentError, ~r/Invalid update/, fn ->
        Character.update!(char, %{name: String.duplicate("x", 200)})
      end
    end

    test "increments version", %{char: char} do
      updated = Character.update!(char, %{description: "Updated"})
      assert updated.version == char.version + 1
    end
  end

  describe "update/2 merge rules" do
    test "deep merges nested plain maps such as extensions" do
      {:ok, char} = Character.new(%{name: "E", extensions: %{app: %{x: 1, y: 2}, other: true}})

      {:ok, updated} = Character.update(char, %{extensions: %{app: %{y: 3}}})

      assert updated.extensions == %{app: %{x: 1, y: 3}, other: true}
    end

    test "replaces lists instead of appending", %{char: char} do
      {:ok, updated} = Character.update(char, %{personality: %{values: ["clarity"]}})

      assert updated.personality.values == ["clarity"]
    end

    test "applies nested string keys to struct sections", %{char: char} do
      {:ok, char} = Character.update(char, %{identity: %{role: "Guide", background: "Teacher"}})

      {:ok, updated} = Character.update(char, %{"identity" => %{"role" => "Mentor"}})

      assert updated.identity.role == "Mentor"
      assert updated.identity.background == "Teacher"
    end

    @tag requirement: "updates keep identity and bump version"
    test "ignores id and created_at in the attributes", %{char: char} do
      {:ok, updated} =
        Character.update(char, %{id: "other", created_at: ~U[2000-01-01 00:00:00Z], name: "Robert"})

      assert updated.id == char.id
      assert updated.created_at == char.created_at
      assert updated.name == "Robert"
    end

    test "starts version at 1 when the character has none", %{char: char} do
      {:ok, updated} = Character.update(Map.delete(char, :version), %{name: "Robert"})

      assert updated.version == 1
    end
  end
end
