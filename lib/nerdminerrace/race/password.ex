defmodule Nerdminerrace.Race.Password do
  @moduledoc false

  @iterations 100_000

  def hash(password) when is_binary(password) and password != "" do
    salt = :crypto.strong_rand_bytes(16)
    digest = :crypto.pbkdf2_hmac(:sha256, password, salt, @iterations, 32)
    Base.encode64(salt) <> "$" <> Base.encode64(digest)
  end

  def verify(nil, _password), do: false
  def verify(_hash, password) when password in [nil, ""], do: false

  def verify(stored, password) when is_binary(stored) and is_binary(password) do
    case String.split(stored, "$", parts: 2) do
      [salt_b64, digest_b64] ->
        with {:ok, salt} <- Base.decode64(salt_b64),
             {:ok, digest} <- Base.decode64(digest_b64) do
          check = :crypto.pbkdf2_hmac(:sha256, password, salt, @iterations, 32)
          byte_size(check) == byte_size(digest) and Plug.Crypto.secure_compare(check, digest)
        else
          _ -> false
        end

      _ ->
        false
    end
  end
end
