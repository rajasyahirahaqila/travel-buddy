<?php

namespace App\Http\Controllers;

use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;

class AuthController extends Controller
{
    // POST /api/register
    public function register(Request $request)
    {
        $request->validate([
            'name' => 'required|string|max:255',
            'email' => 'required|email|unique:users,email',
            'password' => 'required|string|min:6',
        ]);

        $plainToken = Str::random(60);

        $user = User::create([
            'name' => $request->name,
            'email' => $request->email,
            'password' => Hash::make($request->password),
            'phone' => $request->phone,
            'api_token' => $plainToken,
        ]);

        return response()->json([
            'user' => $user,
            'token' => $plainToken,
        ], 201);
    }

    // POST /api/login
    public function login(Request $request)
    {
        $request->validate([
            'email' => 'required|email',
            'password' => 'required|string',
        ]);

        $user = User::where('email', $request->email)->first();

        if (! $user || ! Hash::check($request->password, $user->password)) {
            return response()->json([
                'message' => 'Invalid email or password',
            ], 401);
        }

        $plainToken = Str::random(60);
        $user->api_token = $plainToken;
        $user->save();

        return response()->json([
            'user' => $user,
            'token' => $plainToken,
        ]);
    }

    // POST /api/logout
    public function logout(Request $request)
    {
        $user = $this->userFromToken($request);

        if ($user) {
            $user->api_token = null;
            $user->save();
        }

        return response()->json(['message' => 'Logged out']);
    }

    // GET /api/me
    public function me(Request $request)
    {
        $user = $this->userFromToken($request);

        if (! $user) {
            return response()->json(['message' => 'Unauthenticated'], 401);
        }

        return response()->json($user);
    }

    // PUT /api/me — update profile (name, phone)
    public function updateMe(Request $request)
    {
        $user = $this->userFromToken($request);

        if (! $user) {
            return response()->json(['message' => 'Unauthenticated'], 401);
        }

        $user->name = $request->name ?? $user->name;
        $user->phone = $request->phone ?? $user->phone;
        $user->save();

        return response()->json($user);
    }

    // Looks up the user from the Bearer token sent in the Authorization header.
    private function userFromToken(Request $request)
    {
        $token = $request->bearerToken();

        if (! $token) {
            return null;
        }

        return User::where('api_token', $token)->first();
    }
}
