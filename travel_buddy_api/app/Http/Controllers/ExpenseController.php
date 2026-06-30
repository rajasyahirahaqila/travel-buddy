<?php

namespace App\Http\Controllers;

use App\Models\Expense;
use App\Models\ExpenseSplit;
use App\Models\Trip;
use App\Models\User;
use Illuminate\Http\Request;

class ExpenseController extends Controller
{
    public function index()
    {
        $expenses = Expense::with(['trip', 'payer'])->latest()->get();

        return response()->json($expenses->map(function ($expense) {
            return [
                'id' => $expense->id,
                'title' => $expense->expense_name,
                'category' => $expense->category,
                'amount' => $expense->amount,
                'paid_by' => $expense->payer->name,
                'split_method' => $expense->split_type,
                'participants' => 4,
                'per_person' => $expense->amount / 4,
                'country' => $expense->trip->destination,
                'trip_name' => $expense->trip->trip_name,
            ];
        }));
    }

    public function store(Request $request)
    {
        $trip = Trip::where('destination', $request->country)->first();
        $user = User::where('name', $request->paid_by)->first();

        if (!$trip || !$user) {
            return response()->json([
                'message' => 'Trip or user not found'
            ], 404);
        }

        $expense = Expense::create([
            'trip_id' => $trip->id,
            'paid_by' => $user->id,
            'expense_name' => $request->title,
            'amount' => $request->amount,
            'category' => $request->category,
            'split_type' => $request->split_method ?? 'Equal',
            'notes' => null,
        ]);

        ExpenseSplit::create([
            'expense_id' => $expense->id,
            'user_id' => $user->id,
            'amount_owed' => $request->amount / 4,
            'is_settled' => false,
        ]);

        return response()->json($expense, 201);
    }

    public function show($id)
    {
        return response()->json(
            Expense::with(['trip', 'payer'])->findOrFail($id)
        );
    }

    public function update(Request $request, $id)
    {
        $expense = Expense::findOrFail($id);

        $trip = Trip::where('destination', $request->country)->first();
        $user = User::where('name', $request->paid_by)->first();

        if (!$trip || !$user) {
            return response()->json([
                'message' => 'Trip or user not found'
            ], 404);
        }

        $expense->update([
            'trip_id' => $trip->id,
            'paid_by' => $user->id,
            'expense_name' => $request->title,
            'amount' => $request->amount,
            'category' => $request->category,
            'split_type' => $request->split_method ?? 'Equal',
        ]);

        return response()->json($expense);
    }

    public function destroy($id)
    {
        Expense::findOrFail($id)->delete();

        return response()->json([
            'message' => 'Expense deleted successfully'
        ]);
    }
}