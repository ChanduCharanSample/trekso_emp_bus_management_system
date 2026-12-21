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
        if (Schema::hasTable('trips')) {
            return;
        }

        Schema::create('trips', function (Blueprint $table) {
            $table->bigInteger('id', true);
            $table->bigInteger('route_id');
            $table->bigInteger('bus_id');
            $table->bigInteger('driver_id');
            $table->date('trip_date');
            $table->dateTime('departure_time');
            $table->dateTime('arrival_time')->nullable();
            $table->string('status', 30)->nullable()->default('Scheduled');
            $table->timestamp('created_at')->nullable()->useCurrent();
            $table->foreign('route_id')->references('id')->on('routes');
            $table->foreign('bus_id')->references('id')->on('buses');
            $table->foreign('driver_id')->references('id')->on('drivers');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('trips');
    }
};
