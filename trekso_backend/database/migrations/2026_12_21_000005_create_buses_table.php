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
        if (Schema::hasTable('buses')) {
            return;
        }

        Schema::create('buses', function (Blueprint $table) {
            $table->bigInteger('id', true);
            $table->string('bus_number', 50)->unique();
            $table->string('bus_name', 100)->nullable();
            $table->integer('capacity');
            $table->string('bus_type', 50)->nullable();
            $table->string('status', 30)->nullable()->default('Active');
            $table->timestamp('created_at')->nullable()->useCurrent();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('buses');
    }
};
