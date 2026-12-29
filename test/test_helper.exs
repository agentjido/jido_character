# Start from an empty memory table. Async tests share it, so each one saves
# under ids of its own.
Jido.Character.Persistence.Memory.clear_all()

ExUnit.start(exclude: [:load, :bench])
