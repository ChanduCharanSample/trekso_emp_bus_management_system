<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    private const STOP_ORDER_CHECK = 'chk_route_stops_stop_order_positive';

    /**
     * Safely add the Day 13 route and route-stop fields without altering or
     * deleting any existing route, stop, trip, booking or boarding history.
     */
    public function up(): void
    {
        if (Schema::hasTable('routes') && ! Schema::hasColumn('routes', 'description')) {
            Schema::table('routes', function (Blueprint $table) {
                $table->text('description')->nullable();
            });
        }

        if (Schema::hasTable('route_stops')) {
            Schema::table('route_stops', function (Blueprint $table) {
                if (! Schema::hasColumn('route_stops', 'is_pickup_point')) {
                    $table->boolean('is_pickup_point')->default(true);
                }

                if (! Schema::hasColumn('route_stops', 'is_drop_point')) {
                    $table->boolean('is_drop_point')->default(true);
                }
            });

            $this->assertNoDuplicateStops();

            if (! Schema::hasIndex('route_stops', ['route_id', 'stop_id'])) {
                Schema::table('route_stops', function (Blueprint $table) {
                    $table->unique(['route_id', 'stop_id'], 'route_stops_route_id_stop_id_unique');
                });
            }

            $this->addPositiveStopOrderCheck();
        }
    }

    /**
     * Reverse the additive Day 13 schema changes.
     */
    public function down(): void
    {
        $this->dropPositiveStopOrderCheck();

        if (Schema::hasTable('route_stops')) {
            if (Schema::hasIndex('route_stops', ['route_id', 'stop_id'])) {
                Schema::table('route_stops', function (Blueprint $table) {
                    $table->dropUnique('route_stops_route_id_stop_id_unique');
                });
            }

            Schema::table('route_stops', function (Blueprint $table) {
                if (Schema::hasColumn('route_stops', 'is_pickup_point')) {
                    $table->dropColumn('is_pickup_point');
                }

                if (Schema::hasColumn('route_stops', 'is_drop_point')) {
                    $table->dropColumn('is_drop_point');
                }
            });
        }

        if (Schema::hasTable('routes') && Schema::hasColumn('routes', 'description')) {
            Schema::table('routes', function (Blueprint $table) {
                $table->dropColumn('description');
            });
        }
    }

    /**
     * Avoid silently dropping or merging historical stop associations when a
     * database already contains duplicate route/stop pairs.
     */
    private function assertNoDuplicateStops(): void
    {
        $hasDuplicates = DB::table('route_stops')
            ->select('route_id', 'stop_id')
            ->groupBy('route_id', 'stop_id')
            ->havingRaw('COUNT(*) > 1')
            ->exists();

        if ($hasDuplicates) {
            throw new RuntimeException(
                'Cannot add the unique route/stop constraint because duplicate route_stops records exist. Resolve the duplicates before migrating.'
            );
        }
    }

    private function addPositiveStopOrderCheck(): void
    {
        $driver = DB::connection()->getDriverName();

        if (! in_array($driver, ['mysql', 'mariadb'], true)) {
            return;
        }

        $exists = DB::selectOne(
            'SELECT COUNT(*) AS aggregate FROM information_schema.TABLE_CONSTRAINTS
             WHERE CONSTRAINT_SCHEMA = DATABASE()
               AND TABLE_NAME = ?
               AND CONSTRAINT_NAME = ?',
            ['route_stops', self::STOP_ORDER_CHECK],
        );

        if ((int) ($exists->aggregate ?? 0) === 0) {
            DB::statement(
                'ALTER TABLE `route_stops` ADD CONSTRAINT `'.self::STOP_ORDER_CHECK.'` CHECK (`stop_order` > 0)'
            );
        }
    }

    private function dropPositiveStopOrderCheck(): void
    {
        $driver = DB::connection()->getDriverName();

        if (! in_array($driver, ['mysql', 'mariadb'], true)) {
            return;
        }

        $exists = DB::selectOne(
            'SELECT COUNT(*) AS aggregate FROM information_schema.TABLE_CONSTRAINTS
             WHERE CONSTRAINT_SCHEMA = DATABASE()
               AND TABLE_NAME = ?
               AND CONSTRAINT_NAME = ?',
            ['route_stops', self::STOP_ORDER_CHECK],
        );

        if ((int) ($exists->aggregate ?? 0) > 0) {
            DB::statement(
                'ALTER TABLE `route_stops` DROP CHECK `'.self::STOP_ORDER_CHECK.'`'
            );
        }
    }
};
