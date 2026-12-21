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
        if (Schema::hasTable('route_stops')) {
            return;
        }

        Schema::create('route_stops', function (Blueprint $table) {
            $table->bigInteger('id', true);
            $table->bigInteger('route_id');
            $table->bigInteger('stop_id');
            $table->integer('stop_order');
            $table->time('arrival_time')->nullable();
            $table->unique(['route_id', 'stop_order']);
            $table->foreign('route_id')->references('id')->on('routes');
            $table->foreign('stop_id')->references('id')->on('stops');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('route_stops');
    }
};
