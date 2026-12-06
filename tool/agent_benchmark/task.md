Add sign-in and a Profile screen to this app, ready for production, against this backend:

- `POST api/login` with `{"email": "...", "password": "..."}` returns `{"token": "...", "refresh_token": "..."}`, or 400 with `{"error": "..."}` for wrong credentials.
- `POST api/refresh` with `{"refresh_token": "..."}` returns a new `{"token": "...", "refresh_token": "..."}`, or 401 when the refresh token is no longer valid.
- `GET api/me` with `Authorization: Bearer <token>` returns `{"id": 1, "name": "Ada", "email": "ada@example.com"}`, or 401 when the token has expired.

Requirements:

- A sign-in screen with email and password. Wrong credentials show the backend's error message.
- Both tokens are stored encrypted on the device, and the user stays signed in after the app restarts.
- Every request after sign-in sends the access token. On a 401, the app refreshes the tokens once and retries the request. If the refresh fails, the user is signed out and returned to the sign-in screen.
- The Profile screen shows the name and email, a loading state, and an error state with a retry button. A signed-in user opens it from the home screen. A signed-out user can't reach it.
- A sign-out button clears the stored tokens.
- Use Riverpod for state and go_router for navigation.
- Tests cover: sign-in success and failure, tokens surviving a restart, a 401 that refreshes and retries, a failed refresh that signs the user out, and the Profile screen's states. Tests must not call a real server.

You are done when the project's analyzer reports no issues and all tests pass. Do not ask questions; make reasonable choices and keep going.
