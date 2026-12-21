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
        if (Schema::hasTable('bookings')) {
            return;
        }

        Schema::create('bookings', function (Blueprint $table) {
            $table->bigInteger('id', true);
            $table->bigInteger('employee_id');
            $table->bigInteger('trip_id');
            $table->bigInteger('pickup_stop_id');
            $table->bigInteger('drop_stop_id');
            $table->dateTime('booking_date')->nullable()->useCurrent();
            $table->string('status', 30)->nullable()->default('Pending');
            $table->timestamp('created_at')->nullable()->useCurrent();
            $table->unique(['employee_id', 'trip_id']);
            $table->foreign('employee_id')->references('id')->on('employees');
            $table->foreign('trip_id')->references('id')->on('trips');
            $table->foreign('pickup_stop_id')->references('id')->on('stops');
            $table->foreign('drop_stop_id')->references('id')->on('stops');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('bookings');
    }
};
