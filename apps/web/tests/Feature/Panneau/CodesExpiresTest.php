<?php

namespace Tests\Feature\Panneau;

use App\Livewire\Panneau\Codes;
use App\Models\User;
use App\Relais\Format;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Livewire\Livewire;
use Tests\TestCase;

/** Les codes d'appairage expirés se suppriment (un par un ou tous), jamais un code valide ni un code utilisé ; chaque suppression est journalisée. */
class CodesExpiresTest extends TestCase
{
    use RefreshDatabase;

    private function admin(): User
    {
        return User::factory()->create(['email' => 'admin@clinique.test', 'password' => Hash::make('ancien-mot-de-passe-12')]);
    }

    private function codes(): void
    {
        $passe = Format::maintenant() - 3600 * 1000;
        $futur = Format::maintenant() + 900 * 1000;
        DB::table('relais_codes')->insert([
            ['hash' => str_repeat('a', 64), 'utilise' => false, 'expire_le' => $passe],
            ['hash' => str_repeat('b', 64), 'utilise' => false, 'expire_le' => $passe],
            ['hash' => str_repeat('c', 64), 'utilise' => false, 'expire_le' => $futur],
            ['hash' => str_repeat('d', 64), 'utilise' => true, 'expire_le' => $passe],
        ]);
    }

    public function test_un_code_expire_se_supprime_et_le_geste_est_journalise(): void
    {
        $this->codes();
        Livewire::actingAs($this->admin())->test(Codes::class)
            ->call('supprimer', str_repeat('a', 64))
            ->assertSee('Code expiré supprimé.');
        $this->assertSame(3, DB::table('relais_codes')->count());
        $this->assertNull(DB::table('relais_codes')->where('hash', str_repeat('a', 64))->first());
        $audit = DB::table('relais_audit')->where('action', 'code_expire_supprime')->first();
        $this->assertNotNull($audit);
        $this->assertSame('aaaa…aaaa', $audit->detail, 'seule l\'empreinte tronquée est journalisée');
    }

    public function test_la_colonne_actions_n_est_jamais_vide_un_code_utilise_dit_pourquoi(): void
    {
        $this->codes();
        Livewire::actingAs($this->admin())->test(Codes::class)
            ->assertSee('Actions')
            ->assertSee('Aucune : code utilisé, gardé au journal')
            ->assertSee('Couper')
            ->assertSee('Supprimer');
    }

    public function test_un_code_valide_ou_utilise_ne_se_supprime_jamais(): void
    {
        $this->codes();
        Livewire::actingAs($this->admin())->test(Codes::class)
            ->call('supprimer', str_repeat('c', 64))
            ->assertSee('plus supprimable')
            ->call('supprimer', str_repeat('d', 64))
            ->assertSee('plus supprimable');
        $this->assertSame(4, DB::table('relais_codes')->count());
        $this->assertSame(0, DB::table('relais_audit')->where('action', 'code_expire_supprime')->count());
    }

    public function test_supprimer_tous_les_expires_garde_les_valides_et_les_utilises(): void
    {
        $this->codes();
        Livewire::actingAs($this->admin())->test(Codes::class)
            ->assertSee('Supprimer les codes expirés (2)')
            ->call('supprimerExpires')
            ->assertSee('2 code(s) expiré(s) supprimé(s)');
        $this->assertEqualsCanonicalizing([str_repeat('c', 64), str_repeat('d', 64)], DB::table('relais_codes')->pluck('hash')->all());
        $this->assertSame(1, DB::table('relais_audit')->where('action', 'codes_expires_supprimes')->count());
    }

    public function test_sans_code_expire_le_bouton_est_absent(): void
    {
        DB::table('relais_codes')->insert(['hash' => str_repeat('c', 64), 'utilise' => false, 'expire_le' => Format::maintenant() + 900 * 1000]);
        Livewire::actingAs($this->admin())->test(Codes::class)->assertDontSee('Supprimer les codes expirés');
    }
}
