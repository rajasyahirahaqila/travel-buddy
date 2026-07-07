<?php

namespace App\Http\Controllers;

use App\Models\Expense;
use App\Models\ExpenseSplit;
use App\Models\Trip;
use App\Models\User;
use App\Models\TripMember;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class ExpenseController extends Controller
{
    public function index()
    {
        $expenses = Expense::with(['trip', 'payer', 'splits'])->latest()->get();

        return response()->json(
            $expenses->map(function ($expense) {
                return [
                    'id' => $expense->id,
                    'trip_id' => $expense->trip_id,
                    'title' => $expense->expense_name,
                    'category' => $expense->category,
                    'amount' => $expense->amount,
                    'paid_by_id' => $expense->paid_by,
                    'paid_by' => $expense->payer?->name,
                    'split_method' => $expense->split_type,
                    'participants' => $expense->splits->count(),
                    'per_person' => $expense->splits->count() > 0
                        ? $expense->amount / $expense->splits->count()
                        : 0,
                    'country' => $expense->trip?->destination,
                    'trip_name' => $expense->trip?->trip_name,
                    'splits' => $expense->splits,
                ];
            })
        );
    }

    public function store(Request $request)
    {
        $request->validate([
            'trip_id' => 'required|exists:trips,id',
            'title' => 'required|string|max:255',
            'category' => 'required|string|max:255',
            'amount' => 'required|numeric|min:0.01',
            'paid_by' => 'required|exists:users,id',
            'split_method' => 'required|in:Equal,Custom',
            'splits' => 'nullable|array',
            'splits.*.user_id' => 'required_if:split_method,Custom|exists:users,id',
            'splits.*.amount' => 'required_if:split_method,Custom|numeric|min:0',
        ]);

        $tripMembers = TripMember::where(
            'trip_id',
            $request->trip_id
        )->get();

        if ($tripMembers->isEmpty()) {
            return response()->json([
                'message' => 'This trip has no members.'
            ], 422);
        }

        $payerIsMember = $tripMembers->contains(
            'user_id',
            $request->paid_by
        );

        if (!$payerIsMember) {
            return response()->json([
                'message' => 'The selected payer is not a member of this trip.'
            ], 422);
        }

        try {
            DB::beginTransaction();

            $expense = Expense::create([
                'trip_id' => $request->trip_id,
                'paid_by' => $request->paid_by,
                'expense_name' => $request->title,
                'amount' => $request->amount,
                'category' => $request->category,
                'split_type' => $request->split_method,
                'notes' => null,
            ]);

            if ($request->split_method === 'Equal') {
                $memberCount = $tripMembers->count();

                $amountPerPerson =
                    $request->amount / $memberCount;

                foreach ($tripMembers as $member) {
                    ExpenseSplit::create([
                        'expense_id' => $expense->id,
                        'user_id' => $member->user_id,
                        'amount_owed' => $amountPerPerson,
                        'is_settled' => false,
                    ]);
                }
            }

            if ($request->split_method === 'Custom') {
                if (!$request->has('splits') || empty($request->splits)) {
                    DB::rollBack();

                    return response()->json([
                        'message' => 'Custom split amounts are required.'
                    ], 422);
                }

                $customTotal = collect($request->splits)
                    ->sum('amount');

                if (abs($customTotal - $request->amount) > 0.01) {
                    DB::rollBack();

                    return response()->json([
                        'message' =>
                            'Custom split total must equal the expense amount.'
                    ], 422);
                }

                $tripMemberIds = $tripMembers
                    ->pluck('user_id')
                    ->toArray();

                foreach ($request->splits as $split) {
                    if (!in_array(
                        $split['user_id'],
                        $tripMemberIds
                    )) {
                        DB::rollBack();

                        return response()->json([
                            'message' =>
                                'A selected user is not a member of this trip.'
                        ], 422);
                    }

                    ExpenseSplit::create([
                        'expense_id' => $expense->id,
                        'user_id' => $split['user_id'],
                        'amount_owed' => $split['amount'],
                        'is_settled' => false,
                    ]);
                }
            }

            DB::commit();

            return response()->json(
                $expense->load(['trip', 'payer', 'splits']),
                201
            );
        } catch (\Exception $e) {
            DB::rollBack();

            return response()->json([
                'message' => $e->getMessage()
            ], 500);
        }
    }

    public function show($id)
    {
        $expense = Expense::with([
            'trip',
            'payer',
            'splits'
        ])->findOrFail($id);

        return response()->json($expense);
    }

    public function update(Request $request, $id)
    {
        $request->validate([
            'trip_id' => 'required|exists:trips,id',
            'title' => 'required|string|max:255',
            'category' => 'required|string|max:255',
            'amount' => 'required|numeric|min:0.01',
            'paid_by' => 'required|exists:users,id',
            'split_method' => 'required|in:Equal,Custom',
            'splits' => 'nullable|array',
            'splits.*.user_id' => 'required_if:split_method,Custom|exists:users,id',
            'splits.*.amount' => 'required_if:split_method,Custom|numeric|min:0',
        ]);

        $expense = Expense::findOrFail($id);

        $tripMembers = TripMember::where(
            'trip_id',
            $request->trip_id
        )->get();

        if ($tripMembers->isEmpty()) {
            return response()->json([
                'message' => 'This trip has no members.'
            ], 422);
        }

        $payerIsMember = $tripMembers->contains(
            'user_id',
            $request->paid_by
        );

        if (!$payerIsMember) {
            return response()->json([
                'message' => 'The selected payer is not a member of this trip.'
            ], 422);
        }

        try {
            DB::beginTransaction();

            $expense->update([
                'trip_id' => $request->trip_id,
                'paid_by' => $request->paid_by,
                'expense_name' => $request->title,
                'amount' => $request->amount,
                'category' => $request->category,
                'split_type' => $request->split_method,
            ]);

            ExpenseSplit::where(
                'expense_id',
                $expense->id
            )->delete();

            if ($request->split_method === 'Equal') {
                $memberCount = $tripMembers->count();

                $amountPerPerson =
                    $request->amount / $memberCount;

                foreach ($tripMembers as $member) {
                    ExpenseSplit::create([
                        'expense_id' => $expense->id,
                        'user_id' => $member->user_id,
                        'amount_owed' => $amountPerPerson,
                        'is_settled' => false,
                    ]);
                }
            }

            if ($request->split_method === 'Custom') {
                if (!$request->has('splits') || empty($request->splits)) {
                    DB::rollBack();

                    return response()->json([
                        'message' => 'Custom split amounts are required.'
                    ], 422);
                }

                $customTotal = collect($request->splits)
                    ->sum('amount');

                if (abs($customTotal - $request->amount) > 0.01) {
                    DB::rollBack();

                    return response()->json([
                        'message' =>
                            'Custom split total must equal the expense amount.'
                    ], 422);
                }

                $tripMemberIds = $tripMembers
                    ->pluck('user_id')
                    ->toArray();

                foreach ($request->splits as $split) {
                    if (!in_array(
                        $split['user_id'],
                        $tripMemberIds
                    )) {
                        DB::rollBack();

                        return response()->json([
                            'message' =>
                                'A selected user is not a member of this trip.'
                        ], 422);
                    }

                    ExpenseSplit::create([
                        'expense_id' => $expense->id,
                        'user_id' => $split['user_id'],
                        'amount_owed' => $split['amount'],
                        'is_settled' => false,
                    ]);
                }
            }

            DB::commit();

            return response()->json(
                $expense->load(['trip', 'payer', 'splits'])
            );
        } catch (\Exception $e) {
            DB::rollBack();

            return response()->json([
                'message' => $e->getMessage()
            ], 500);
        }
    }

    public function destroy($id)
    {
        $expense = Expense::findOrFail($id);

        try {
            DB::beginTransaction();

            ExpenseSplit::where(
                'expense_id',
                $expense->id
            )->delete();

            $expense->delete();

            DB::commit();

            return response()->json([
                'message' => 'Expense deleted successfully'
            ]);
        } catch (\Exception $e) {
            DB::rollBack();

            return response()->json([
                'message' => $e->getMessage()
            ], 500);
        }
    }
}