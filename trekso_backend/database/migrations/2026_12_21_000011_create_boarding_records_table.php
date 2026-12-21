<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        if (Schema::hasTable('boarding_records')) {
            return;
        }

        Schema::create('boarding_records', function (Blueprint $table) {
            $table->bigInteger('id', true);
            $table->bigInteger('booking_id')->unique();
            $table->dateTime('boarded_at')->nullable();
            $table->dateTime('dropped_at')->nullable();
            $table->bigInteger('boarding_stop_id');
            $table->bigInteger('drop_stop_id');
            $table->bigInteger('recorded_by')->nullable();
            $table->string('status', 30)->nullable()->default('Pending');
            $table->timestamp('created_at')->nullable()->useCurrent();
            $table->foreign('booking_id')->references('id')->on('bookings');
            $table->foreign('boarding_stop_id')->references('id')->on('stops');
            $table->foreign('drop_stop_id')->references('id')->on('stops');
            $table->foreign('recorded_by')->references('id')->on('users');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('boarding_records');
    }
};
