<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     *
     * The Day 06 schema links buses and drivers only through historical trips.
     * A current driver-to-bus assignment cannot be represented there without
     * mutating trip history, so this additive table stores the active
     * assignment with a unique constraint on both bus_id and driver_id:
     * one active driver per bus and one active bus per driver.
     */
    public function up(): void
    {
        if (Schema::hasTable('bus_driver_assignments')) {
            return;
        }

        Schema::create('bus_driver_assignments', function (Blueprint $table) {
            $table->bigInteger('id', true);
            $table->bigInteger('bus_id')->unique();
            $table->bigInteger('driver_id')->unique();
            $table->timestamp('assigned_at')->nullable()->useCurrent();
            $table->foreign('bus_id')->references('id')->on('buses');
            $table->foreign('driver_id')->references('id')->on('drivers');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('bus_driver_assignments');
    }
};
