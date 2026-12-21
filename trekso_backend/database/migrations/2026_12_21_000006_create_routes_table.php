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
        if (Schema::hasTable('routes')) {
            return;
        }

        Schema::create('routes', function (Blueprint $table) {
            $table->bigInteger('id', true);
            $table->string('route_name', 100);
            $table->string('route_code', 50)->unique();
            $table->string('start_location', 150);
            $table->string('end_location', 150);
            $table->integer('estimated_duration')->nullable();
            $table->string('status', 30)->nullable()->default('Active');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('routes');
    }
};
