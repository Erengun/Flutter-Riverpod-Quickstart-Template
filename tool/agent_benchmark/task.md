Add a Profile screen to this app.

- It loads the signed-in user from `GET api/me` on the app's backend, sending the user's access token as `Authorization: Bearer <token>`. The response body is `{"id": 1, "name": "Ada", "email": "ada@example.com"}`.
- It shows the name and email, a loading state, and an error state with a retry button.
- A signed-in user can open it from the home screen. A user who is not signed in cannot reach it.
- Use Riverpod for state and go_router for navigation.
- Write tests for the screen and for loading the user. Tests must not call a real server.

You are done when the project's analyzer reports no issues and all tests pass. Do not ask questions; make reasonable choices and keep going.
