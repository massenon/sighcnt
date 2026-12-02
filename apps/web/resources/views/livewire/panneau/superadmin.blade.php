<div>
    @include('livewire.panneau._entete', ['titre' => 'Comptes superadmin', 'description' => 'Les comptes qui administrent le relais : création par commande, mot de passe, sessions, double facteur.', 'regle' => 'Un compte se crée par commande (relais:superadmin, tâche cron à usage unique sur cPanel) : pas d’inscription publique. Mot de passe de 12 caractères au moins.'])
    @if($message)<p class="message" role="status">{{ $message }}</p>@endif
    @if($erreur)<p class="erreur" role="alert">{{ $erreur }}</p>@endif
    <div class="carte">
        <h2>Comptes</h2>
        <div class="defile" role="region" tabindex="0" aria-label="Tableau défilant"><table>
            <thead><tr><th>Courriel</th><th>Créé</th><th>Dernière connexion</th><th>Double facteur</th></tr></thead>
            <tbody>
            @foreach($comptes as $c)
                <tr>
                    <td>{{ $c->email }}</td>
                    <td>{{ $c->created_at ? $c->created_at->timezone('Africa/Porto-Novo')->format('d/m/Y') : 'n/d' }}</td>
                    <td>{{ \App\Relais\Format::depuis($c->derniere ? (int) $c->derniere : null) }}</td>
                    <td><span class="puce attention">Non activé</span></td>
                </tr>
            @endforeach
            </tbody>
        </table></div>
    </div>
    <div class="carte">
        <h2>Sessions ouvertes</h2>
        @if($sessions->isEmpty())
            <p class="vide">Aucune session enregistrée.</p>
        @else
            <div class="defile" role="region" tabindex="0" aria-label="Tableau défilant"><table>
                <thead><tr><th>Appareil</th><th>Adresse</th><th>Depuis</th></tr></thead>
                <tbody>
                @foreach($sessions as $s)
                    <tr><td>{{ \App\Livewire\Panneau\Superadmin::appareil($s->user_agent) }}</td><td>{{ \App\Livewire\Panneau\Superadmin::adresse($s->ip_address) }}</td><td>{{ \App\Relais\Format::depuis((int) $s->last_activity * 1000) }}</td></tr>
                @endforeach
                </tbody>
            </table></div>
        @endif
    </div>
    <div class="carte" id="sms">
        <h2>SMS du relais</h2>
        <p class="note">Le relais transporte des SMS déjà composés par la mère et les efface après l’envoi. Cette section ne montre que des compteurs et des noms de paramètres : jamais un numéro, jamais un texte, jamais une valeur du fichier de réglages.</p>
        <div class="defile" role="region" tabindex="0" aria-label="Tableau défilant"><table>
            <tbody>
                <tr>
                    <th>Fournisseur en service</th>
                    <td>{{ $sms['fournisseur'] !== '' ? ucfirst($sms['fournisseur']) : 'Non choisi' }}
                        @if($sms['configuree'])<span class="puce ok">prête</span>@else<span class="puce alerte">non configurée</span>@endif
                    </td>
                </tr>
                <tr>
                    <th>Paramètres du fournisseur</th>
                    <td>Identifiants : {{ $sms['identifiantsDefinis'] ? 'défini' : 'non défini' }} · Expéditeur : {{ $sms['expediteurDefini'] ? 'défini' : 'non défini' }}
                        @unless($sms['configuree'])<div class="note">À renseigner dans le fichier de réglages du relais (.env). Tant qu’ils manquent, aucun envoi ne part.</div>@endunless
                    </td>
                </tr>
                <tr>
                    <th>Plafond du jour</th>
                    <td>{{ $sms['envoyesAujourdhui'] }} envoyé(s) sur {{ $sms['reglages']['plafond_jour'] }}
                        @if($sms['plafondRestant'] === 0)<span class="puce alerte">plafond atteint</span>@endif
                    </td>
                </tr>
                <tr><th>En file d’attente</th><td>{{ $sms['planifies'] }} planifié(s), {{ $sms['enCours'] }} en cours d’envoi</td></tr>
                <tr><th>Refusés (24 h)</th><td>{{ $sms['refusesAujourdhui'] }}</td></tr>
            </tbody>
        </table></div>
        <p><a href="{{ route('panneau.sms') }}">Ouvrir la passerelle SMS</a></p>
    </div>
    <form class="formulaire" wire:submit="changerMotDePasse">
        <label for="actuel">Mot de passe actuel</label>
        <span class="mdp"><input id="actuel" type="password" wire:model="actuel" autocomplete="current-password" required>@include('panneau._oeil')</span>
        <label for="nouveau">Nouveau mot de passe (8 caractères au moins)</label>
        <span class="mdp"><input id="nouveau" type="password" wire:model="nouveau" autocomplete="new-password" required>@include('panneau._oeil')</span>
        <label for="confirmation">Confirmation</label>
        <span class="mdp"><input id="confirmation" type="password" wire:model="confirmation" autocomplete="new-password" required>@include('panneau._oeil')</span>
        <p><button class="btn" type="submit">Changer le mot de passe</button></p>
    </form>
    <p class="note">Le double facteur n’est pas encore pris en charge par le relais : la colonne le dit au lieu de le laisser supposer.</p>
</div>
