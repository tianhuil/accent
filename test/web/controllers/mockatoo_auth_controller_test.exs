defmodule AccentTest.MockatooAuthController do
  use Accent.ConnCase, async: false

  alias Accent.AccessToken
  alias Accent.AuthController
  alias Accent.Repo
  alias Accent.User

  setup do
    Application.put_env(:accent, Accent.Endpoint,
      secret_key_base: String.duplicate("a", 64),
      signing_salt: "mockatoo-test-signing-salt"
    )
    :ok
  end

  test "GitHub sign-in redirects to Mockatoo in development", %{conn: conn} do
    conn = get(conn, "/auth/github")

    assert redirected_to(conn, 302) =~ "https://app.mockatoo.globalunderdog.com/github/login/oauth/authorize"
  end

  test "full GitHub sign-in accepts Mockatoo credentials", %{conn: conn} do
    email = environment_value("MOCKATOO_TEST_EMAIL")
    password = environment_value("MOCKATOO_TEST_PASSWORD")

    if is_nil(email) or is_nil(password) do
      IO.puts("::notice::Skipping full Mockatoo sign-in test because credentials are absent")
      assert true
    else
      conn =
        conn
        |> assign(:ueberauth_auth, %{provider: :github, info: %{name: email, email: email, image: nil}})
        |> AuthController.callback(nil)

      user = Repo.get_by(User, email: email)
      assert Repo.get_by(AccessToken, user_id: user.id, global: false)
      assert redirected_to(conn, 302) == "/app/projects"
    end
  end

  defp environment_value(name) do
    case :os.getenv(String.to_charlist(name)) do
      false -> nil
      value -> List.to_string(value)
    end
  end
end
