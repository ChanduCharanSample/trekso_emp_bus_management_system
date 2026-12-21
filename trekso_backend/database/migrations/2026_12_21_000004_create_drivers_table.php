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
        if (Schema::hasTable('drivers')) {
            return;
        }

        Schema::create('drivers', function (Blueprint $table) {
            $table->bigInteger('id', true);
            $table->bigInteger('user_id')->unique();
            $table->string('driver_code', 50)->unique();
            $table->string('license_number', 100);
            $table->date('license_expiry')->nullable();
            $table->integer('experience_years')->nullable();
            $table->string('availability_status', 30)->nullable()->default('Available');
            $table->timestamp('created_at')->nullable()->useCurrent();
            $table->foreign('user_id')->references('id')->on('users');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('drivers');
    }
};
